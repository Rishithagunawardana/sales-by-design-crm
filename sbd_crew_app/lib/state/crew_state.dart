import 'package:flutter/material.dart';
import '../models/crew_models.dart';
import '../services/api_client.dart';
import '../services/device_services.dart';

class BigActionSpec {
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool isGold;
  final bool isCobalt;

  BigActionSpec({
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.isGold = false,
    this.isCobalt = false,
  });
}

class CrewState extends ChangeNotifier {
  final SbdApiClient api = SbdApiClient();

  CrewScreen screen = CrewScreen.login;
  CrewScreen? prevScreenBeforeOverview;
  CrewScreen? prevScreenBeforeJobSheet;

  bool initialized = false;
  bool isLoading = false;
  bool isSyncing = false;
  String? errorBanner;
  String? statusToast;

  bool darkMode = false;
  bool offlineMode = false;
  bool viewingTomorrow = false;
  bool isTruckLeader = false;
  bool isMovingSpeedLock = false;
  bool passengerUnlocked = false;
  bool keysAtWarehouseTicked = false;

  // U19: Can't Get In Wait Timer State
  bool cantGetInActive = false;
  String cantGetInReason = 'Keysafe code wrong';
  DateTime? cantGetInStartedAt;

  // U31: Universal Start Day / End Day Punctuality & Geofence State
  String usualStartTime = '08:30';
  bool isLateStart = false;
  bool shiftGeofenceFlagged = false;
  String? shiftLocationStatus;
  DateTime? originalStartTap;
  String? shiftStartPhotoRef;
  String? shiftStartPhotoRemoteUrl;

  // U23: True if any stop on the run requires collecting keys from warehouse
  bool get hasKeysAtWarehouseStops => stops.any((s) =>
      s.accessInstructions.toLowerCase().contains('keys at warehouse') ||
      s.accessType.toLowerCase().contains('warehouse'));

  // E13: 2-second tap debounce map
  final Map<String, DateTime> _tapTimestamps = {};

  bool _isDebouncedTap(String key, {int windowMs = 2000}) {
    final now = DateTime.now();
    final prev = _tapTimestamps[key];
    if (prev != null && now.difference(prev).inMilliseconds < windowMs) {
      return true;
    }
    _tapTimestamps[key] = now;
    return false;
  }

  // U16: Live Truck Contents (loaded from /api/truck_contents.php)
  List<TruckContentItem> truckContents = [];
  String truckContentsBadge = 'Empty';
  bool truckContentsLoading = false;
  bool truckContentsChecked = false;

  List<TruckContentItem> get activeTruckContents =>
      truckContents.where((i) => !i.unloaded && !i.missing).toList();

  Future<void> loadTruckContents() async {
    if (activeVehicleId == null || activeVehicleId! <= 0) {
      truckContents = [];
      truckContentsBadge = 'Empty';
      notifyListeners();
      return;
    }
    truckContentsLoading = true;
    notifyListeners();
    try {
      final data = await api.getTruckContents(
        vehicleId: activeVehicleId!,
        runId: activeRunId,
      );
      final groups = data['groups'] is Map
          ? Map<String, dynamic>.from(data['groups'] as Map)
          : const <String, dynamic>{};
      final parsed = <TruckContentItem>[];

      void parseGroup(String groupKey) {
        final list = (groups[groupKey] as List?) ?? const [];
        for (final raw in list.whereType<Map<String, dynamic>>()) {
          final cid = _toInt(raw['id']);
          final targetTruck = raw['target_truck_name']?.toString().trim();
          final destAddr = (raw['destination_job_address'] ??
                  raw['destination_type'] ??
                  '')
              .toString()
              .trim();
          parsed.add(
            TruckContentItem(
              id: 'tc_${cid ?? parsed.length + 1}',
              contentId: cid,
              name: _nonEmpty(raw['item_name']?.toString(), 'Truck Item'),
              qty: (_toInt(raw['quantity']) ?? 1).clamp(1, 99),
              role: (raw['item_role'] ?? 'keep').toString().toLowerCase(),
              destination: targetTruck != null && targetTruck.isNotEmpty
                  ? 'Move to $targetTruck${destAddr.isNotEmpty ? ' · $destAddr' : ''}'
                  : (destAddr.isNotEmpty ? destAddr : 'Warehouse / Run item'),
              group: groupKey,
              photoUrl: api.resolveUrl(raw['photo_url']?.toString()),
              targetTruckName: targetTruck,
            ),
          );
        }
      }

      parseGroup('for_today');
      parseGroup('move_other_truck');
      parseGroup('unload_first');
      parseGroup('stays_on');

      truckContents = parsed;
      truckContentsBadge = (data['badge'] ?? 'Empty').toString();
    } catch (_) {
      // Best-effort; don't block main run load
    } finally {
      truckContentsLoading = false;
      notifyListeners();
    }
  }

  void markTruckCheckedAndOpenLoad() {
    truckContentsChecked = true;
    go(CrewScreen.loadTruck);
  }

  Future<void> unloadFirstGroup() async {
    final ids = <int>[];
    for (final it in truckContents) {
      if (it.group == 'unload_first' && !it.unloaded && !it.missing) {
        it.unloaded = true;
        if (it.contentId != null) ids.add(it.contentId!);
      }
    }
    notifyListeners();

    if (ids.isNotEmpty && activeVehicleId != null) {
      await _syncOrQueue('Unload rejects to warehouse', () async {
        await api.unloadTruckGroup(vehicleId: activeVehicleId!, ids: ids);
      });
    }
  }

  Future<void> markTruckItemMissing(
    TruckContentItem item, {
    bool atWarehouse = false,
  }) async {
    item.missing = true;
    notifyListeners();

    if (item.contentId != null && activeVehicleId != null) {
      await _syncOrQueue('Report missing truck item: ${item.name}', () async {
        await api.reportTruckMissing(
          truckContentId: item.contentId!,
          vehicleId: activeVehicleId!,
          atWarehouse: atWarehouse,
        );
      });
    }
  }

  Future<void> reportExtraTruckItem(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    notifyListeners();

    if (activeVehicleId != null) {
      await _syncOrQueue('Report extra truck item: $clean', () async {
        await api.reportTruckExtra(
          vehicleId: activeVehicleId!,
          itemName: clean,
        );
      });
    }
  }

  Future<void> triggerCantGetIn(String reason) async {
    final s = currentStopOrNull;
    final cleanReason = reason.trim().isEmpty ? 'Keysafe code wrong' : reason.trim();
    cantGetInActive = true;
    cantGetInReason = cleanReason;
    cantGetInStartedAt = DateTime.now();
    if (s != null) {
      s.gotInYes = false;
      problems.insert(
        0,
        ProblemReport(
          id: 'p_${DateTime.now().millisecondsSinceEpoch}',
          type: "Can't get in at property",
          notes: '$cleanReason at ${s.address}',
          status: offlineMode ? 'Queued Offline' : 'Sent to Dispatch',
          timestamp: _nowFormatted(),
        ),
      );
    }
    notifyListeners();

    if (s?.stopId != null) {
      await _syncOrQueue("Can't get in ($cleanReason)", () async {
        await api.cantGetIn(
          stopId: s!.stopId!,
          runId: activeRunId,
          reason: cleanReason,
          outcome: 'Wait',
          minutesWaited: 0,
        );
        await api.saveStopStep(
          stopId: s.stopId!,
          currentStep: s.step.name,
          accessResult: 'No',
        );
      });
    }
  }

  Future<void> resolveCantGetIn(String outcome) async {
    final s = currentStopOrNull;
    final mins = cantGetInStartedAt != null
        ? DateTime.now().difference(cantGetInStartedAt!).inMinutes.clamp(1, 300)
        : 1;
    final reasonSnapshot = cantGetInReason;
    cantGetInActive = false;
    cantGetInStartedAt = null;
    if (outcome == 'Got in' && s != null) {
      s.gotInYes = true;
    }
    notifyListeners();

    if (s?.stopId != null) {
      await _syncOrQueue('Can\'t get in outcome: $outcome', () async {
        await api.cantGetIn(
          stopId: s!.stopId!,
          runId: activeRunId,
          reason: reasonSnapshot,
          outcome: outcome,
          minutesWaited: mins,
        );
      });
      if (outcome == 'Skip and come back' || outcome == 'Reschedule') {
        await loadRunForActiveDate();
      }
    }
  }

  void toggleKeysAtWarehouse() {
    keysAtWarehouseTicked = !keysAtWarehouseTicked;
    notifyListeners();
  }

  // Backend metadata
  int? activeRunId;
  int? activeVehicleId;
  int? activeShiftId;
  int? userId;
  String userRole = 'Removalist Crew';
  String officePhone = '0491 570 156';
  DateTime? _cl1StartedAt;

  // User & Shift
  String userName = '';
  String firstName = 'Crew';
  String initials = 'CR';
  String truckName = 'No Truck Assigned';
  String truckRego = '';
  String crewNames = '';
  String? shiftStart;
  String? shiftEnd;

  // Checklist 1 (Leaving Warehouse)
  final Map<String, bool> cl1 = {
    'load_secured': false,
    'truck_photo': false,
    'equipment_on_board': false,
    'truck_check': false,
    'access_checked': false,
    'pickups_checked': false,
  };
  String? loadedTruckPhotoRef;
  String? loadedTruckPhotoRemoteUrl;
  bool leftWarehouse = false;

  // End of Day
  bool truckReturnPhotoSaved = false;
  String? truckReturnPhotoRef;
  String? truckReturnPhotoRemoteUrl;
  String truckReturnNotes = '';
  String truckReturnStatus = 'Empty Return';

  // Active pointers
  int activeStopIndex = 0;
  int activePickupIndex = 0;

  // Offline sync queue
  final List<PendingSyncItem> pendingSync = [];

  // Dynamic data collections
  List<WarehouseItem> warehouseItems = [];
  List<PickupStop> pickups = [];
  List<RunStop> stops = [];
  List<ProblemReport> problems = [];
  Map<String, Map<String, int>> weekCounts = {};

  CrewState();

  Future<void> init() async {
    await api.init();
    initialized = true;
    notifyListeners();
  }

  String get activeDateYmd {
    final now = DateTime.now();
    final target = viewingTomorrow ? now.add(const Duration(days: 1)) : now;
    final y = target.year.toString().padLeft(4, '0');
    final m = target.month.toString().padLeft(2, '0');
    final d = target.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String get activeDateHeader {
    final now = DateTime.now();
    final target = viewingTomorrow ? now.add(const Duration(days: 1)) : now;
    const days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];
    final dow = days[target.weekday - 1];
    final mon = months[target.month - 1];
    final suffix = viewingTomorrow ? 'TOMORROW' : 'TODAY';
    return '$dow ${target.day} $mon · $suffix';
  }

  bool get hasPickups => pickups.isNotEmpty;

  PickupStop? get currentPickup {
    if (pickups.isEmpty) return null;
    return pickups[activePickupIndex.clamp(0, pickups.length - 1)];
  }

  bool get allPickupsDone =>
      pickups.isEmpty || pickups.every((p) => p.completed || p.skipped);

  bool get hasStops => stops.isNotEmpty;

  RunStop? get currentStopOrNull {
    if (stops.isEmpty) return null;
    return stops[activeStopIndex.clamp(0, stops.length - 1)];
  }

  RunStop get currentStop => stops[activeStopIndex.clamp(0, stops.length - 1)];

  void clearError() {
    errorBanner = null;
    notifyListeners();
  }

  // ---------- Authentication ----------

  Future<String?> signInWithCredentials(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      return 'Please enter your email address and password.';
    }
    isLoading = true;
    errorBanner = null;
    notifyListeners();

    try {
      final res = await api.login(email, password);
      offlineMode = false;
      _applyUser(res['user'] as Map<String, dynamic>?);
      await api.saveCredentials(
        email: email.trim(),
        password: password,
      );
      await loadRunForActiveDate();
      screen = CrewScreen.home;
      _sendTelemetryPing('App opened');
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Sign in failed: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> signInWithBiometrics({
    required String fallbackEmail,
    required String fallbackPassword,
  }) async {
    final authResult = await DeviceServices.authenticateBiometrics(
      reason: 'Authenticate to unlock SBD Crew and load your assigned run',
    );
    if (!authResult.authenticated) {
      return authResult.message;
    }

    isLoading = true;
    errorBanner = null;
    notifyListeners();

    try {
      // 1. If we already have a live PHP session cookie, verify it via ?action=me
      if (api.hasSessionCookie) {
        try {
          final meRes = await api.me();
          if (meRes['user'] is Map<String, dynamic>) {
            offlineMode = false;
            _applyUser(meRes['user'] as Map<String, dynamic>);
            await loadRunForActiveDate();
            screen = CrewScreen.home;
            _sendTelemetryPing('Biometric unlock');
            return null;
          }
        } catch (_) {
          // Session expired — fall through to saved credentials
        }
      }

      // 2. Try saved credentials or currently entered credentials against backend
      final saved = await api.getSavedCredentials();
      final savedEmail = (saved['email'] as String? ?? '').trim();
      final savedPass = (saved['password'] as String? ?? '');

      final emailToUse = savedEmail.isNotEmpty ? savedEmail : fallbackEmail.trim();
      final passToUse = savedPass.isNotEmpty ? savedPass : fallbackPassword;

      if (emailToUse.isNotEmpty && passToUse.isNotEmpty) {
        try {
          final res = await api.login(emailToUse, passToUse);
          offlineMode = false;
          _applyUser(res['user'] as Map<String, dynamic>?);
          await api.saveCredentials(
            email: emailToUse,
            password: passToUse,
          );
          await loadRunForActiveDate();
          screen = CrewScreen.home;
          _sendTelemetryPing('Biometric login');
          return null;
        } on ApiException catch (e) {
          return e.message;
        } catch (e) {
          return 'Sign in failed: $e';
        }
      }

      return 'Sign in once with your CRM email and password to enable biometric unlock.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _clearAllRunCollections() {
    activeRunId = null;
    activeVehicleId = null;
    activeShiftId = null;
    truckName = 'No Truck Assigned';
    truckRego = '';
    crewNames = userName;
    shiftStart = null;
    shiftEnd = null;
    shiftStartPhotoRef = null;
    shiftStartPhotoRemoteUrl = null;
    leftWarehouse = false;
    loadedTruckPhotoRef = null;
    loadedTruckPhotoRemoteUrl = null;
    truckReturnPhotoSaved = false;
    truckReturnPhotoRef = null;
    truckReturnPhotoRemoteUrl = null;
    truckReturnNotes = '';
    truckReturnStatus = 'Empty Return';
    cl1.updateAll((k, v) => false);
    activeStopIndex = 0;
    activePickupIndex = 0;
    warehouseItems = [];
    pickups = [];
    stops = [];
    problems = [];
    weekCounts = {};
  }

  Future<void> signOut() async {
    await api.logout();
    pendingSync.clear();
    _clearAllRunCollections();
    viewingTomorrow = false;
    errorBanner = null;
    screen = CrewScreen.login;
    notifyListeners();
  }

  void _applyUser(Map<String, dynamic>? u) {
    if (u == null) return;
    userId = _toInt(u['id']);
    final name = (u['name'] ?? 'Crew Member').toString().trim();
    userName = name.isEmpty ? 'Crew Member' : name;
    userRole = (u['role'] ?? 'Removalist Crew').toString();
    final parts = userName.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    firstName = parts.isNotEmpty ? parts.first : 'Crew';
    if (parts.length >= 2) {
      initials = '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    } else if (parts.isNotEmpty) {
      initials = parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    } else {
      initials = 'CR';
    }
  }

  // ---------- Load Runs & Jobs from Backend ----------

  Future<void> loadRunForActiveDate() async {
    isLoading = true;
    errorBanner = null;
    notifyListeners();

    try {
      final data = await api.getJobs(activeDateYmd);
      _hydrateFromJobsPayload(data);
      _loadWeekOverview();
      if (!viewingTomorrow && activeVehicleId != null && activeVehicleId! > 0) {
        loadTruckContents();
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        screen = CrewScreen.login;
        errorBanner = 'Session expired. Please sign in again.';
      } else {
        errorBanner = e.message;
        if (e.isNetworkError) offlineMode = true;
      }
    } catch (e) {
      errorBanner = 'Failed to load runs: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadWeekOverview() async {
    try {
      final now = DateTime.now();
      final ymd =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final raw = await api.getWeek(ymd, days: 7);
      final parsed = <String, Map<String, int>>{};
      raw.forEach((k, v) {
        if (v is Map) {
          parsed[k] = {
            'stops': _toInt(v['stops']) ?? 0,
            'done': _toInt(v['done']) ?? 0,
          };
        }
      });
      weekCounts = parsed;
      notifyListeners();
    } catch (_) {
      // Non-blocking schedule metadata
    }
  }

  void _hydrateFromJobsPayload(Map<String, dynamic> data) {
    if (data['user'] is Map<String, dynamic>) {
      _applyUser(data['user'] as Map<String, dynamic>);
    }

    final rawOffice = data['office_phone']?.toString().trim() ?? '';
    if (rawOffice.isNotEmpty) {
      officePhone = rawOffice;
    }

    // Shift (U31 punctuality & geofence)
    final shift = data['shift'] as Map<String, dynamic>?;
    if (shift != null) {
      activeShiftId = _toInt(shift['id']);
      shiftStart = shift['start_time_formatted']?.toString();
      shiftEnd = shift['end_time_formatted']?.toString();
      shiftLocationStatus = shift['start_location_status']?.toString();
      final atWh = _toInt(shift['start_at_warehouse']);
      shiftGeofenceFlagged =
          atWh == 0 && (shiftLocationStatus ?? '').isNotEmpty;
      final tapStr = shift['start_tap_time']?.toString();
      originalStartTap = tapStr != null ? DateTime.tryParse(tapStr) : null;
      final remoteStartPhoto =
          (shift['start_photo_url'] ?? shift['photo_url'])?.toString().trim();
      if (remoteStartPhoto != null && remoteStartPhoto.isNotEmpty) {
        shiftStartPhotoRemoteUrl = remoteStartPhoto;
        shiftStartPhotoRef = remoteStartPhoto;
      }
    } else {
      activeShiftId = null;
      shiftStart = null;
      shiftEnd = null;
      shiftLocationStatus = null;
      shiftGeofenceFlagged = false;
      originalStartTap = null;
      shiftStartPhotoRef = null;
      shiftStartPhotoRemoteUrl = null;
    }

    // Problems
    final rawProblems = (data['problems'] as List?) ?? const [];
    problems = rawProblems.whereType<Map<String, dynamic>>().map((p) {
      final rawStatus = (p['status'] ?? 'Open').toString();
      final seenBy = p['seen_by_dispatch_name']?.toString() ?? '';
      String displayStatus = rawStatus;
      if (rawStatus == 'Open') {
        displayStatus =
            seenBy.isNotEmpty ? 'Seen by Dispatch' : 'Sent to Dispatch';
      }
      return ProblemReport(
        id: 'p_${p['id']}',
        type: (p['problem_type'] ?? 'Issue').toString(),
        notes: (p['notes'] ?? '').toString(),
        status: displayStatus,
        timestamp: _formatTimeShort(p['reported_at']?.toString()),
        photoRef: api.resolveUrl(p['photo_url']?.toString()),
      );
    }).toList();

    // Runs
    final runs = (data['runs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    if (runs.isEmpty) {
      activeRunId = null;
      activeVehicleId = null;
      truckName = 'No Truck Assigned';
      truckRego = '';
      crewNames = userName;
      warehouseItems = [];
      pickups = [];
      stops = [];
      leftWarehouse = false;
      loadedTruckPhotoRef = null;
      loadedTruckPhotoRemoteUrl = null;
      cl1.updateAll((k, v) => false);
      return;
    }

    final run = runs.first;
    activeRunId = _toInt(run['id']);
    activeVehicleId = _toInt(run['vehicle_id']);
    truckName = (run['vehicle_name'] ?? 'Assigned Truck').toString();
    truckRego = (run['vehicle_rego'] ?? '').toString();

    final crewList = (run['crew'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map((c) => (c['name'] ?? '').toString().trim())
            .where((n) => n.isNotEmpty)
            .toList() ??
        [];
    crewNames = crewList.isNotEmpty ? crewList.join(', ') : userName;

    final leaderId = _toInt(run['truck_leader_id']);
    isTruckLeader = (leaderId == null || leaderId == userId);

    // Checklist 1 state from backend
    final cl1Raw = run['cl1_checks'];
    cl1.updateAll((k, v) => false);
    if (cl1Raw is Map) {
      for (final key in cl1.keys) {
        final v = cl1Raw[key];
        cl1[key] = (v == true || v == 1 || v == '1');
      }
    }
    final remoteTruckPhoto = api.resolveUrl(run['loaded_truck_photo_url']?.toString());
    if (remoteTruckPhoto != null && remoteTruckPhoto.isNotEmpty) {
      loadedTruckPhotoRemoteUrl = run['loaded_truck_photo_url']?.toString();
      loadedTruckPhotoRef = remoteTruckPhoto;
      cl1['truck_photo'] = true;
    } else {
      loadedTruckPhotoRef = null;
      loadedTruckPhotoRemoteUrl = null;
    }
    leftWarehouse = (run['left_warehouse_at']?.toString().trim().isNotEmpty ?? false);

    // Parse stops, warehouse items (reverse stop order), and pickups
    final rawStops = (run['stops'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final parsedStops = <RunStop>[];
    final parsedPickups = <PickupStop>[];
    final seenPickupIds = <int>{};
    final whByStopOrder = <int, List<WarehouseItem>>{};

    for (final rawStop in rawStops) {
      final stopType = (rawStop['stop_type'] ?? 'Install').toString();
      final stopId = _toInt(rawStop['id']);
      final jobId = _toInt(rawStop['job_id']);
      final stopOrder = _toInt(rawStop['stop_order']) ?? (parsedStops.length + 1);

      // Extract pickups attached to this stop
      final rawPks = (rawStop['pickups'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      for (final pk in rawPks) {
        final pkId = _toInt(pk['id']);
        if (pkId != null && seenPickupIds.contains(pkId)) continue;
        if (pkId != null) seenPickupIds.add(pkId);
        final pkStatus = (pk['pickup_status'] ?? 'Pending').toString();
        final pkItems = ((pk['items'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((it) => PickupItem(
                  id: 'pi_${it['id']}',
                  sourcingId: _toInt(it['id']),
                  name: (it['item_name'] ?? 'Item').toString(),
                  roomName: (it['room_name'] ?? '').toString(),
                  qty: (_toInt(it['required_quantity']) ?? 1).clamp(1, 99),
                  imageUrl: api.resolveUrl(it['item_photo']?.toString()),
                  collected: _toBool(it['pickup_collected']),
                  notThere: _toBool(it['pickup_not_there']),
                ))
            .toList();

        parsedPickups.add(
          PickupStop(
            id: 'pk_${pkId ?? parsedPickups.length + 1}',
            pickupId: pkId,
            jobId: _toInt(pk['job_id']) ?? jobId,
            title: (pk['name'] ?? 'Supplier / Property Pickup').toString(),
            address: (pk['address'] ?? rawStop['client_address'] ?? 'Address TBD').toString(),
            contactName: (pk['contact_name'] ?? pk['name'] ?? 'Site Contact').toString(),
            phone: (pk['contact_phone'] ?? '').toString(),
            accessDetails: (pk['access_details'] ?? '').toString(),
            accessDetailsMasked: (pk['access_details_masked'] ?? '').toString(),
            hasKeysafeCode: _toBool(pk['has_keysafe_code']),
            arrived: pkStatus == 'Arrived' || pkStatus == 'Completed',
            arrivedAt: (pk['arrived_at_formatted']?.toString().trim().isNotEmpty ?? false)
                ? pk['arrived_at_formatted'].toString()
                : null,
            completed: pkStatus == 'Completed',
            skipped: pkStatus == 'Skipped',
            isFutureJob: _toBool(pk['is_future_job']),
            jobInstallDate: pk['job_install_date']?.toString(),
            crewOvernightChoice: pk['crew_overnight_choice']?.toString(),
            items: pkItems,
          ),
        );
      }

      // Skip standalone pickup stops from the job stops list
      if (stopType == 'Pickup') continue;

      final address = (rawStop['client_address'] ?? 'Property Address TBD').toString();
      final suburb = _extractSuburb(address);

      // Warehouse items for this stop
      final rawWh = (rawStop['warehouse_items'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final whList = <WarehouseItem>[];
      for (final it in rawWh) {
        final req = (_toInt(it['required_quantity']) ?? 1).clamp(1, 99);
        final loaded = _toInt(it['loaded_quantity']) ?? (_toBool(it['is_loaded']) ? req : 0);
        final dims = _formatDimensions(it);
        whList.add(
          WarehouseItem(
            id: 'w_${it['id']}',
            sourcingId: _toInt(it['id']),
            jobId: jobId,
            name: _buildItemDisplayName(it),
            bay: _nonEmpty(it['warehouse_bay']?.toString(), 'Bay General'),
            stopLabel: 'Stop $stopOrder · $suburb',
            room: _nonEmpty(it['room_name']?.toString(), 'General'),
            requiredQty: req,
            loadedQty: loaded.clamp(0, req),
            imageUrl: api.resolveUrl(it['item_photo']?.toString()),
            dimensions: dims,
            fitResult: it['fit_result']?.toString(),
            updatedAfterRun: _toBool(it['updated_after_run']),
          ),
        );
      }
      whByStopOrder[stopOrder] = whList;

      // Room items
      final rawItems = (rawStop['items'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final roomItems = rawItems.map((it) {
        final req = (_toInt(it['required_quantity']) ?? 1).clamp(1, 99);
        final noteParts = <String>[
          if ((it['placement_notes']?.toString().trim() ?? '').isNotEmpty)
            it['placement_notes'].toString().trim(),
          if ((it['attribute']?.toString().trim() ?? '').isNotEmpty)
            it['attribute'].toString().trim(),
          if (_formatDimensions(it) != null) _formatDimensions(it)!,
        ];
        return RoomItem(
          id: 'r_${it['id']}',
          sourcingId: _toInt(it['id']),
          room: _nonEmpty(it['room_name']?.toString(), 'General'),
          name: req > 1
              ? '${_buildItemDisplayName(it)} (x$req)'
              : _buildItemDisplayName(it),
          notes: noteParts.isNotEmpty ? noteParts.join(' · ') : 'Place as per styling plan',
          requiredQty: req,
          imageUrl: api.resolveUrl(it['item_photo']?.toString()),
          dimensions: _formatDimensions(it),
          crewNote: it['crew_note']?.toString().trim(),
          crewNoteAcked: (it['crew_note_ack_by']?.toString().trim().isNotEmpty ?? false),
          crewNoteReply: it['crew_note_reply']?.toString().trim(),
          placed: _toBool(it['is_checked']),
          notPlaced: _toBool(it['not_placed']),
          notPlacedReason: it['not_placed_reason']?.toString(),
          placedBy: it['placed_by_name']?.toString(),
        );
      }).toList();

      // Quote/Before Room Photos & Layout Photos
      final photoRefs = <String, RoomPhotoRef>{};
      final rawRoomPhotos = (rawStop['room_photos'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final rawRoomNotes = rawStop['room_notes'] is Map
          ? Map<String, dynamic>.from(rawStop['room_notes'] as Map)
          : <String, dynamic>{};

      for (final rp in rawRoomPhotos) {
        final rName = _nonEmpty(rp['room_name']?.toString(), 'General');
        final urls = ((rp['photos'] as List?) ?? const [])
            .map((u) => api.resolveUrl(u?.toString()))
            .whereType<String>()
            .toList();
        final noteObj = rawRoomNotes[rName] is Map
            ? Map<String, dynamic>.from(rawRoomNotes[rName] as Map)
            : const <String, dynamic>{};
        photoRefs[rName] = RoomPhotoRef(
          roomName: rName,
          beforePhotos: urls,
          layoutPhotoUrl: api.resolveUrl(rp['layout_photo_url']?.toString()),
          layoutPhotoNote: rp['layout_photo_note']?.toString(),
          description: noteObj['description']?.toString(),
          clientNotes: noteObj['client_notes']?.toString(),
          internalNotes: noteObj['internal_notes']?.toString(),
        );
      }

      // Uploaded departure/completion photos per room
      final capturedMap = <String, bool>{};
      final capturedRefsMap = <String, List<String>>{};
      final roomSet = <String>{
        ...roomItems.map((e) => e.room),
        ...photoRefs.keys,
      };
      if (roomSet.isEmpty) roomSet.add('General');
      for (final r in roomSet) {
        capturedMap[r] = false;
        capturedRefsMap[r] = [];
      }
      final rawDepPhotos = (rawStop['departure_photos'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      for (final dp in rawDepPhotos) {
        final rName = _nonEmpty(dp['room_name']?.toString(), 'General');
        final url = api.resolveUrl(dp['url']?.toString());
        if (url != null) {
          capturedMap[rName] = true;
          capturedRefsMap.putIfAbsent(rName, () => []).add(url);
        }
      }

      // Damage logs
      final rawDamages = (rawStop['damage_logs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final damageLogs = rawDamages.map((d) {
        String? firstPhoto;
        final pj = d['photos_json']?.toString() ?? '';
        if (pj.isNotEmpty) {
          final match = RegExp(r'"([^"]+)"').firstMatch(pj);
          if (match != null) {
            firstPhoto = api.resolveUrl(match.group(1)?.replaceAll(r'\/', '/'));
          }
        }
        return DamageLog(
          id: 'dmg_${d['id']}',
          damageType: _nonEmpty(d['damage_type']?.toString(), 'Pre-existing'),
          room: _nonEmpty(d['room_name']?.toString(), 'General'),
          description: (d['description'] ?? '').toString(),
          timestamp: _formatTimeShort(d['created_at']?.toString()),
          photoRef: firstPhoto,
        );
      }).toList();

      // Access details & code extraction
      final rawAccess = (rawStop['access_details'] ?? '').toString().trim();
      final maskedAccess = (rawStop['access_details_masked'] ?? '').toString().trim();
      final hasKeysafe = _toBool(rawStop['has_keysafe_code']);
      final extractedCode = _extractKeysafeCode(rawAccess);
      final accessType = hasKeysafe
          ? 'Keysafe'
          : (rawAccess.toLowerCase().contains('owner')
              ? 'Call Owner'
              : (rawAccess.toLowerCase().contains('agent') ? 'Agent' : 'Access Info'));

      final statusStr = _nonEmpty(rawStop['status']?.toString(), 'Not Started');
      final stepStr = (rawStop['current_step'] ?? '').toString().toLowerCase();
      StopStep parsedStep = StopStep.drive;
      if (statusStr == 'Arrived') {
        switch (stepStr) {
          case 'rooms':
            parsedStep = StopStep.rooms;
          case 'camera':
          case 'photos':
            parsedStep = StopStep.camera;
          case 'leave':
            parsedStep = StopStep.leave;
          default:
            parsedStep = StopStep.arrive;
        }
      }

      parsedStops.add(
        RunStop(
          id: 's_${stopId ?? parsedStops.length + 1}',
          stopId: stopId,
          jobId: jobId,
          runId: activeRunId,
          stopOrder: stopOrder,
          type: stopType,
          address: address,
          suburb: suburb,
          clientName: _nonEmpty(rawStop['client_name']?.toString(), 'Client'),
          clientPhone: (rawStop['client_phone'] ?? '').toString(),
          eta: _nonEmpty(rawStop['planned_time']?.toString(), 'TBC'),
          accessType: accessType,
          keysafeCode: extractedCode ?? (hasKeysafe ? 'ON FILE' : accessType.toUpperCase()),
          accessInstructions: rawAccess.isNotEmpty ? rawAccess : 'Check with stylist or office for property entry.',
          accessInstructionsMasked: maskedAccess.isNotEmpty ? maskedAccess : 'Entry details verified on file',
          stylistName: rawStop['stylist_name']?.toString(),
          stylistPhone: rawStop['stylist_phone']?.toString(),
          sizeLabel: _nonEmpty(rawStop['size_label']?.toString(), 'Medium'),
          status: statusStr,
          step: parsedStep,
          arrivedAt: rawStop['arrived_at_formatted']?.toString().trim().isNotEmpty == true
              ? rawStop['arrived_at_formatted'].toString()
              : null,
          gotInYes: (rawStop['access_result']?.toString() == 'Yes'),
          preDamageChecked: _toBool(rawStop['pre_damage_checked']) ||
              damageLogs.any((d) => d.damageType != 'Caused during our job'),
          postDamageChecked: _toBool(rawStop['post_damage_checked']) ||
              damageLogs.any((d) => d.damageType == 'Caused during our job'),
          truckParked: statusStr == 'Arrived' && parsedStep != StopStep.arrive,
          ownerCallStatus: rawStop['owner_call_status']?.toString(),
          items: roomItems,
          capturedRoomPhotos: capturedMap,
          roomCapturedPhotoRefs: capturedRefsMap,
          roomPhotoRefs: photoRefs,
          cl3Checks: {
            'keys_returned': statusStr == 'Departed',
            'lights_off': statusStr == 'Departed',
            'doors_locked': statusStr == 'Departed',
            'site_tidy': statusStr == 'Departed' ||
                (rawStop['cleanup_done_at']?.toString().trim().isNotEmpty ??
                    false),
          },
          damageLogs: damageLogs,
          whatSlowedDown: rawStop['what_slowed_down']?.toString(),
          truckSpaceAfter: rawStop['truck_space_after']?.toString(),
          propertySecuredPhotoRef:
              api.resolveUrl(rawStop['property_secured_photo_url']?.toString()),
          propertySecuredPhotoRemoteUrl:
              rawStop['property_secured_photo_url']?.toString(),
          cleanupRubbish: _toBool(rawStop['cleanup_rubbish']),
          cleanupProtection: _toBool(rawStop['cleanup_protection']),
          cleanupVacuum: _toBool(rawStop['cleanup_vacuum']),
          cleanupVacuumSkipped: _toBool(rawStop['cleanup_vacuum_skipped']),
          cleanupSkipReason: rawStop['cleanup_skip_reason']?.toString(),
          cleanupPhotoRef:
              api.resolveUrl(rawStop['cleanup_photo_url']?.toString()),
          cleanupDoneAt: rawStop['cleanup_done_at']?.toString(),
          preDamageNote: rawStop['pre_damage_note']?.toString(),
          postDamageSignoffBy: rawStop['post_damage_signoff_by']?.toString(),
          postDamageSignoffAt: rawStop['post_damage_signoff_at']?.toString(),
          crewSignoffBy: rawStop['crew_signoff_by']?.toString(),
          signoffStatus: rawStop['signoff_status']?.toString(),
          signoffRequestedAt: rawStop['signoff_requested_at'] != null
              ? DateTime.tryParse(rawStop['signoff_requested_at'].toString())
              : null,
          signoffNotes: rawStop['signoff_notes']?.toString(),
        ),
      );
    }

    // Reverse stop order for warehouse loading (last stop loaded first!)
    final sortedOrders = whByStopOrder.keys.toList()..sort((a, b) => b.compareTo(a));
    warehouseItems = [
      for (final ord in sortedOrders) ...whByStopOrder[ord]!,
    ];
    pickups = parsedPickups;
    stops = parsedStops;

    // Point activeStopIndex to first non-departed stop
    final firstOpen = stops.indexWhere((s) => s.status != 'Departed');
    activeStopIndex = firstOpen == -1 ? 0 : firstOpen;

    final firstOpenPickup = pickups.indexWhere((p) => !p.completed && !p.skipped);
    activePickupIndex = firstOpenPickup == -1 ? 0 : firstOpenPickup;
  }

  // ---------- Offline Sync Queue ----------

  Future<void> _syncOrQueue(String label, Future<void> Function() apiCall) async {
    if (offlineMode) {
      pendingSync.add(PendingSyncItem(label: label, task: apiCall));
      notifyListeners();
      return;
    }
    try {
      await apiCall();
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        offlineMode = true;
        pendingSync.add(PendingSyncItem(label: label, task: apiCall));
        notifyListeners();
      } else {
        errorBanner = e.message;
        notifyListeners();
      }
    } catch (_) {
      pendingSync.add(PendingSyncItem(label: label, task: apiCall));
      notifyListeners();
    }
  }

  Future<void> flushPendingSync() async {
    if (pendingSync.isEmpty || isSyncing) return;
    isSyncing = true;
    notifyListeners();

    final remaining = <PendingSyncItem>[];
    for (final item in List<PendingSyncItem>.from(pendingSync)) {
      try {
        await item.task();
      } catch (_) {
        remaining.add(item);
      }
    }
    pendingSync
      ..clear()
      ..addAll(remaining);
    if (pendingSync.isEmpty) {
      offlineMode = false;
      await loadRunForActiveDate();
    }
    isSyncing = false;
    notifyListeners();
  }

  // ---------- Navigation & Toggles ----------

  void go(CrewScreen target) {
    if (target == CrewScreen.dayOverview && screen != CrewScreen.dayOverview) {
      prevScreenBeforeOverview = screen;
    }
    if (target == CrewScreen.jobSheet && screen != CrewScreen.jobSheet) {
      prevScreenBeforeJobSheet = screen;
    }
    if (target == CrewScreen.checklist1) {
      _cl1StartedAt ??= DateTime.now();
    }
    screen = target;
    notifyListeners();
    _persistRunStage(target);
  }

  void _persistRunStage(CrewScreen target) {
    if (activeRunId == null || viewingTomorrow) return;
    final stageKey = switch (target) {
      CrewScreen.loadTruck => 'load-truck',
      CrewScreen.checklist1 => 'checklist-1',
      CrewScreen.pickupFlow => 'pickup-flow',
      CrewScreen.stopFlow => 'stop-flow',
      CrewScreen.endOfDay => 'end-of-day',
      _ => null,
    };
    if (stageKey == null) return;
    api
        .saveRunStage(
          runId: activeRunId!,
          currentStage: stageKey,
          activeStopId: currentStopOrNull?.stopId,
          activePickupId: currentPickup?.pickupId,
        )
        .catchError((_) => <String, dynamic>{});
  }

  void toggleTheme() {
    darkMode = !darkMode;
    notifyListeners();
  }

  Future<void> toggleOffline() async {
    offlineMode = !offlineMode;
    notifyListeners();
    if (!offlineMode && pendingSync.isNotEmpty) {
      await flushPendingSync();
    }
  }

  Future<void> toggleTomorrow() async {
    viewingTomorrow = !viewingTomorrow;
    notifyListeners();
    await loadRunForActiveDate();
  }

  Future<void> toggleTruckLeader({String reason = 'Not here'}) async {
    isTruckLeader = !isTruckLeader;
    notifyListeners();
    if (isTruckLeader && activeRunId != null) {
      await _syncOrQueue('Take over Truck Leader', () async {
        if (userId != null && userId! > 0) {
          try {
            await api.updateLeader(
              runId: activeRunId!,
              truckLeaderId: userId!,
              reason: reason,
            );
            return;
          } catch (_) {
            // Fallback to crew_app.php endpoint
          }
        }
        await api.takeOverLeader(activeRunId!);
      });
    }
  }

  // ---------- Shift Start / End ----------

  Future<void> startShift({required PickedPhoto photo}) async {
    final nowFormatted = _nowFormatted();
    shiftStart = nowFormatted;
    shiftEnd = null;
    shiftStartPhotoRef = photo.localPath;
    notifyListeners();

    await _syncOrQueue('Start Day clock-in', () async {
      final uploadedUrl = await api.uploadPhotoBase64(photo.base64DataUrl);
      shiftStartPhotoRemoteUrl = uploadedUrl;
      shiftStartPhotoRef = uploadedUrl;
      final pos = await DeviceServices.getCurrentLocation();
      final res = await api.startDay(
        dateYmd: activeDateYmd,
        lat: pos?.latitude,
        lng: pos?.longitude,
        startPhotoUrl: uploadedUrl,
      );
      final shift = res['shift'] as Map<String, dynamic>?;
      if (shift != null) {
        activeShiftId = _toInt(shift['id']);
        shiftStart = shift['start_time_formatted']?.toString() ?? nowFormatted;
        shiftLocationStatus = shift['start_location_status']?.toString();
        final atWh = _toInt(shift['start_at_warehouse']);
        shiftGeofenceFlagged =
            atWh == 0 && (shiftLocationStatus ?? '').isNotEmpty;
        originalStartTap = DateTime.now();
        final remotePhoto = shift['start_photo_url']?.toString().trim();
        if (remotePhoto != null && remotePhoto.isNotEmpty) {
          shiftStartPhotoRemoteUrl = remotePhoto;
          shiftStartPhotoRef = remotePhoto;
        }
        notifyListeners();
      }
    });
  }

  // ---------- Load Truck ----------

  void tapWarehouseItem(WarehouseItem item) {
    if (viewingTomorrow) return;
    if (item.loadedQty < item.requiredQty) {
      item.loadedQty++;
    } else {
      item.loadedQty = 0;
    }
    notifyListeners();

    if (item.sourcingId != null) {
      final targetQty = item.loadedQty;
      _syncOrQueue('Load ${item.name}', () async {
        await api.toggleWarehouseLoad(
          sourcingId: item.sourcingId!,
          loadedQuantity: targetQty,
        );
      });
    }
  }

  Future<void> recordWarehouseFit(
    WarehouseItem item,
    String fitResult, {
    String note = '',
    PickedPhoto? photo,
  }) async {
    item.fitResult = fitResult;
    if (fitResult != "Didn't fit" && item.loadedQty < item.requiredQty) {
      item.loadedQty = item.requiredQty;
    }
    notifyListeners();

    if (item.sourcingId != null) {
      await _syncOrQueue('Fit result: $fitResult', () async {
        String? uploadedUrl;
        if (photo != null) {
          uploadedUrl = await api.uploadPhotoBase64(photo.base64DataUrl);
        }
        await api.recordFit(
          sourcingId: item.sourcingId!,
          fitResult: fitResult,
          fitNote: note,
          fitPhotoUrl: uploadedUrl,
        );
      });
    }
  }

  bool get allWarehouseLoaded =>
      warehouseItems.isEmpty || warehouseItems.every((w) => w.isResolved);

  // ---------- Checklist 1 ----------

  void toggleCl1(String key) {
    if (viewingTomorrow) return;
    _cl1StartedAt ??= DateTime.now();
    cl1[key] = !(cl1[key] ?? false);
    notifyListeners();

    if (activeRunId != null) {
      final snapshot = Map<String, bool>.from(cl1);
      _syncOrQueue('Save Checklist 1', () async {
        await api.saveCl1Progress(
          runId: activeRunId!,
          checks: snapshot,
          loadedTruckPhotoUrl: loadedTruckPhotoRemoteUrl,
        );
      });
    }
  }

  Future<void> saveCl1TruckPhoto(PickedPhoto photo) async {
    if (viewingTomorrow) return;
    _cl1StartedAt ??= DateTime.now();
    loadedTruckPhotoRef = photo.localPath;
    cl1['truck_photo'] = true;
    notifyListeners();

    await _syncOrQueue('Upload loaded truck photo', () async {
      final uploadedUrl = await api.uploadPhotoBase64(photo.base64DataUrl);
      loadedTruckPhotoRemoteUrl = uploadedUrl;
      if (activeRunId != null) {
        await api.saveCl1Progress(
          runId: activeRunId!,
          checks: Map<String, bool>.from(cl1),
          loadedTruckPhotoUrl: uploadedUrl,
        );
      }
    });
  }

  bool get cl1Complete => cl1.values.every((v) => v);

  Future<void> finishChecklist1() async {
    leftWarehouse = true;
    if (!allPickupsDone) {
      screen = CrewScreen.pickupFlow;
    } else if (hasStops) {
      screen = CrewScreen.stopFlow;
    } else {
      screen = CrewScreen.endOfDay;
    }
    notifyListeners();

    if (activeRunId != null) {
      final dur = _cl1StartedAt != null
          ? DateTime.now().difference(_cl1StartedAt!).inSeconds
          : 30;
      final snapshot = Map<String, bool>.from(cl1);
      await _syncOrQueue('Leave Warehouse', () async {
        final pos = await DeviceServices.getCurrentLocation();
        await api.leaveWarehouse(
          runId: activeRunId!,
          checks: snapshot,
          loadedTruckPhotoUrl: loadedTruckPhotoRemoteUrl,
          durationSeconds: dur,
          lat: pos?.latitude,
          lng: pos?.longitude,
        );
      });
    }
  }

  // ---------- Pickup Flow ----------

  Future<void> arriveAtPickup() async {
    final pk = currentPickup;
    if (pk == null) return;
    if (_isDebouncedTap('pk-arrive-${pk.id}')) return;
    pk.arrived = true;
    pk.arrivedAt = _nowFormatted();
    notifyListeners();

    if (pk.pickupId != null) {
      await _syncOrQueue('Arrive at pickup', () async {
        final res = await api.updatePickupStatus(
          pickupId: pk.pickupId!,
          status: 'Arrived',
        );
        final updated = res['pickup'] as Map<String, dynamic>?;
        if (updated != null) {
          if (updated['access_details_masked'] != null) {
            pk.accessDetails = updated['access_details_masked'].toString();
          }
          if (updated['arrived_at_formatted']?.toString().isNotEmpty ?? false) {
            pk.arrivedAt = updated['arrived_at_formatted'].toString();
          }
          notifyListeners();
        }
      });
    }
  }

  void togglePickupItem(PickupItem item) {
    if (_isDebouncedTap('pk-item-${item.id}')) return;
    item.collected = !item.collected;
    if (item.collected) item.notThere = false;
    notifyListeners();

    if (item.sourcingId != null) {
      final col = item.collected;
      final nt = item.notThere;
      _syncOrQueue('Pickup item ${item.name}', () async {
        await api.togglePickupItem(
          sourcingId: item.sourcingId!,
          collected: col,
          notThere: nt,
        );
      });
    }
  }

  void markPickupItemNotThere(PickupItem item) {
    item.notThere = !item.notThere;
    if (item.notThere) item.collected = false;
    notifyListeners();

    if (item.sourcingId != null) {
      final col = item.collected;
      final nt = item.notThere;
      _syncOrQueue('Pickup item missing ${item.name}', () async {
        await api.togglePickupItem(
          sourcingId: item.sourcingId!,
          collected: col,
          notThere: nt,
        );
      });
    }
  }

  Future<void> savePickupOvernightChoice(PickupStop pk, String choice) async {
    if (choice == 'stay_on_truck' || choice == 'unload_warehouse') {
      pk.crewOvernightChoice = choice;
      notifyListeners();
    }
    if (pk.pickupId != null) {
      await _syncOrQueue('Pickup overnight choice: $choice', () async {
        await api.savePickupOvernightChoice(
          pickupId: pk.pickupId!,
          runId: activeRunId,
          vehicleId: activeVehicleId,
          choice: choice,
        );
      });
    }
  }

  Future<void> completePickup() async {
    final pk = currentPickup;
    if (pk == null) return;
    pk.completed = true;
    final nextPk = pickups.indexWhere((p) => !p.completed && !p.skipped);
    if (nextPk != -1) {
      activePickupIndex = nextPk;
      screen = CrewScreen.pickupFlow;
    } else if (hasStops) {
      final openStop = stops.indexWhere((s) => s.status != 'Departed');
      activeStopIndex = openStop == -1 ? 0 : openStop;
      screen = CrewScreen.stopFlow;
    } else {
      screen = CrewScreen.endOfDay;
    }
    notifyListeners();
    _persistRunStage(screen);

    if (pk.pickupId != null) {
      await _syncOrQueue('Complete pickup', () async {
        await api.updatePickupStatus(
          pickupId: pk.pickupId!,
          status: 'Completed',
        );
      });
    }
  }

  Future<void> skipPickup(String reason) async {
    final pk = currentPickup;
    if (pk == null) return;
    pk.skipped = true;
    final nextPk = pickups.indexWhere((p) => !p.completed && !p.skipped);
    if (nextPk != -1) {
      activePickupIndex = nextPk;
      screen = CrewScreen.pickupFlow;
    } else if (hasStops) {
      final openStop = stops.indexWhere((s) => s.status != 'Departed');
      activeStopIndex = openStop == -1 ? 0 : openStop;
      screen = CrewScreen.stopFlow;
    } else {
      screen = CrewScreen.endOfDay;
    }
    notifyListeners();

    if (pk.pickupId != null) {
      await _syncOrQueue('Skip pickup', () async {
        await api.updatePickupStatus(
          pickupId: pk.pickupId!,
          status: 'Skipped',
          skipReason: reason,
        );
      });
    }
  }

  // ---------- Stop Flow (Drive -> Arrive -> Rooms -> Camera -> Leave) ----------

  void unlockPassenger() {
    passengerUnlocked = true;
    notifyListeners();
  }

  Future<void> arriveAtStop() async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.status = 'Arrived';
    s.arrivedAt = _nowFormatted();
    s.step = StopStep.arrive;
    isMovingSpeedLock = false;
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('Arrive at ${s.suburb}', () async {
        final pos = await DeviceServices.getCurrentLocation();
        final res = await api.updateStopStatus(
          stopId: s.stopId!,
          status: 'Arrived',
          lat: pos?.latitude,
          lng: pos?.longitude,
          accuracy: pos?.accuracy,
        );
        final updated = res['stop'] as Map<String, dynamic>?;
        if (updated != null &&
            (updated['arrived_at_formatted']?.toString().isNotEmpty ?? false)) {
          s.arrivedAt = updated['arrived_at_formatted'].toString();
          notifyListeners();
        }
      });
    }
  }

  void setStopStep(StopStep step) {
    final s = currentStopOrNull;
    if (s == null) return;
    s.step = step;
    notifyListeners();

    if (s.stopId != null) {
      final stepName = step.name;
      _syncOrQueue('Step $stepName', () async {
        await api.saveStopStep(
          stopId: s.stopId!,
          currentStep: stepName,
          cl2Checks: step == StopStep.rooms
              ? {
                  'got_in': s.gotInYes,
                  'pre_damage': s.preDamageChecked,
                  'truck_parked': s.truckParked,
                }
              : null,
        );
      });
    }
  }

  void toggleGotIn(bool val) {
    final s = currentStopOrNull;
    if (s == null) return;
    s.gotInYes = val;
    notifyListeners();

    if (s.stopId != null) {
      _syncOrQueue('Access result', () async {
        await api.saveStopStep(
          stopId: s.stopId!,
          currentStep: s.step.name,
          accessResult: val ? 'Yes' : 'No',
        );
      });
    }
  }

  Future<void> reportCantGetIn() async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.gotInYes = false;
    problems.insert(
      0,
      ProblemReport(
        id: 'p_${DateTime.now().millisecondsSinceEpoch}',
        type: "Can't get in at property",
        notes: 'Access blocked at ${s.address}',
        status: offlineMode ? 'Queued Offline' : 'Sent to Dispatch',
        timestamp: _nowFormatted(),
      ),
    );
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('Access blocked', () async {
        await api.saveStopStep(
          stopId: s.stopId!,
          currentStep: s.step.name,
          accessResult: 'No',
        );
      });
    }
  }

  void togglePreDamageChecked() {
    final s = currentStopOrNull;
    if (s == null) return;
    s.preDamageChecked = !s.preDamageChecked;
    notifyListeners();

    if (s.preDamageChecked && s.stopId != null) {
      _syncOrQueue('Pre-damage walk checked', () async {
        await api.markDamageChecked(stopId: s.stopId!, phase: 'pre');
      });
    }
  }

  void togglePostDamageChecked() {
    final s = currentStopOrNull;
    if (s == null) return;
    s.postDamageChecked = !s.postDamageChecked;
    notifyListeners();

    if (s.postDamageChecked && s.stopId != null) {
      _syncOrQueue('Post-damage walk checked', () async {
        await api.markDamageChecked(stopId: s.stopId!, phase: 'post');
      });
    }
  }

  // U43: Save Clean up done before leaving property (uploads local photo first)
  Future<void> saveU43Cleanup({
    required bool rubbish,
    required bool protection,
    required bool vacuum,
    required bool vacuumSkipped,
    String skipReason = '',
    required String photoRef,
  }) async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.cleanupRubbish = rubbish;
    s.cleanupProtection = protection;
    s.cleanupVacuum = vacuum;
    s.cleanupVacuumSkipped = vacuumSkipped;
    s.cleanupSkipReason = vacuumSkipped ? skipReason : null;
    s.cleanupPhotoRef = photoRef;
    s.cleanupDoneAt = DateTime.now().toIso8601String();
    s.cl3Checks['site_tidy'] = true;
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('U43 Clean up done', () async {
        String remotePhotoUrl = photoRef;
        final isRemote = photoRef.startsWith('http://') ||
            photoRef.startsWith('https://') ||
            photoRef.startsWith('uploads/') ||
            photoRef.startsWith('/uploads/');
        if (!isRemote && photoRef.isNotEmpty) {
          remotePhotoUrl = await api.uploadCleanupPhoto(
            stopId: s.stopId!,
            filePath: photoRef,
          );
          s.cleanupPhotoRef = api.resolveUrl(remotePhotoUrl) ?? remotePhotoUrl;
          notifyListeners();
        }
        await api.saveCleanup(
          stopId: s.stopId!,
          rubbish: rubbish,
          protection: protection,
          vacuum: vacuum,
          vacuumSkipped: vacuumSkipped,
          skipReason: skipReason,
          photoUrl: remotePhotoUrl,
        );
      });
    }
    statusToast = vacuumSkipped
        ? 'Clean up saved (vacuum skipped — Admin notified)'
        : 'Clean up saved & photo uploaded';
    notifyListeners();
  }

  // U44: Save written arrival "No damage" note (replaces one-tap, includes GPS)
  Future<void> saveU44NoDamageArrival(String note) async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.preDamageChecked = true;
    s.preDamageNote = note;
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('U44 Arrival no-damage note', () async {
        final pos = await DeviceServices.getCurrentLocation();
        await api.u44NoDamageArrival(
          stopId: s.stopId!,
          note: note,
          lat: pos?.latitude,
          lng: pos?.longitude,
        );
      });
    }
    statusToast = 'Arrival inspection note saved';
    notifyListeners();
  }

  // U44: Truck Leader leaving no-damage sign-off (includes GPS)
  Future<void> saveU44NoDamageLeaving() async {
    final s = currentStopOrNull;
    if (s == null) return;
    final actor = userName.isNotEmpty
        ? userName
        : (firstName.isNotEmpty ? firstName : 'Truck Leader');
    s.postDamageChecked = true;
    s.postDamageSignoffBy = actor;
    s.postDamageSignoffAt = DateTime.now().toIso8601String();
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('U44 Leaving Truck Leader sign-off', () async {
        final pos = await DeviceServices.getCurrentLocation();
        await api.u44NoDamageLeaving(
          stopId: s.stopId!,
          lat: pos?.latitude,
          lng: pos?.longitude,
        );
      });
    }
    statusToast = 'Leaving no-damage sign-off saved';
    notifyListeners();
  }

  // U44: Log 2-photo Damage or Not Clean issue (arrival or leaving)
  Future<void> logU44Issue({
    required String stage, // 'arrival' | 'leaving'
    required String issueKind, // 'damage' | 'not_clean'
    required String room,
    required String note,
    required PickedPhoto closeupPhoto,
    required PickedPhoto widePhoto,
  }) async {
    final s = currentStopOrNull;
    if (s == null) return;
    final dmgType = stage == 'leaving'
        ? 'Caused during our job'
        : (issueKind == 'not_clean'
            ? 'Not clean (arrival)'
            : 'Pre-existing damage (arrival)');
    final actor = userName.isNotEmpty
        ? userName
        : (firstName.isNotEmpty ? firstName : 'Crew');

    s.damageLogs.add(DamageLog(
      id: 'u44_${DateTime.now().millisecondsSinceEpoch}',
      damageType: dmgType,
      room: room,
      description: note,
      timestamp: _nowFormatted(),
      photoRef: closeupPhoto.localPath,
    ));
    if (stage == 'arrival') {
      s.preDamageChecked = true;
    } else {
      s.postDamageChecked = true;
      s.postDamageSignoffBy = actor;
      s.postDamageSignoffAt = DateTime.now().toIso8601String();
    }
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('U44 Log $dmgType ($room)', () async {
        await api.u44LogIssue(
          stopId: s.stopId!,
          jobId: s.jobId,
          stage: stage,
          issueKind: issueKind,
          roomName: room,
          note: note,
          closeupPath: closeupPhoto.localPath,
          widePath: widePhoto.localPath,
        );
      });
    }
    statusToast = stage == 'leaving'
        ? 'New damage logged (2 photos) — Admin notified'
        : 'Arrival issue logged with 2 photos';
    notifyListeners();
  }

  void toggleTruckParked() {
    final s = currentStopOrNull;
    if (s == null) return;
    s.truckParked = !s.truckParked;
    notifyListeners();
  }

  Future<void> addDamageLog({
    required String damageType,
    required String room,
    required String desc,
    required PickedPhoto photo,
  }) async {
    final s = currentStopOrNull;
    if (s == null) return;

    s.damageLogs.insert(
      0,
      DamageLog(
        id: 'dmg_${DateTime.now().millisecondsSinceEpoch}',
        damageType: damageType,
        room: room,
        description: desc,
        timestamp: _nowFormatted(),
        photoRef: photo.localPath,
      ),
    );
    if (damageType == 'Caused during our job') {
      s.postDamageChecked = true;
    } else {
      s.preDamageChecked = true;
    }
    notifyListeners();

    if (s.jobId != null) {
      await _syncOrQueue('Log property damage', () async {
        final pos = await DeviceServices.getCurrentLocation();
        await api.createDamageLog(
          jobId: s.jobId!,
          runId: s.runId ?? activeRunId,
          stopId: s.stopId,
          damageType: damageType,
          roomName: room,
          description: desc,
          photoBase64: photo.base64DataUrl,
          lat: pos?.latitude,
          lng: pos?.longitude,
        );
      });
    }
  }

  Future<void> ackCrewNote(RoomItem item, {String? reply}) async {
    item.crewNoteAcked = true;
    if (reply != null && reply.trim().isNotEmpty) {
      item.crewNoteReply = reply.trim();
    }
    notifyListeners();

    if (item.sourcingId != null) {
      await _syncOrQueue('Acknowledge crew note', () async {
        await api.ackCrewNote(sourcingId: item.sourcingId!, reply: reply);
      });
    }
  }

  void toggleRoomItem(RoomItem item) {
    if (_isDebouncedTap('room-item-${item.id}')) return;
    final s = currentStopOrNull;
    if (s == null) return;
    item.placed = !item.placed;
    if (item.placed) {
      item.notPlaced = false;
      item.notPlacedReason = null;
      item.placedBy = firstName;
    } else {
      item.placedBy = null;
    }
    notifyListeners();

    if (s.stopId != null && item.sourcingId != null) {
      final isChecked = item.placed;
      _syncOrQueue('Place ${item.name}', () async {
        await api.toggleItemPlaced(
          stopId: s.stopId!,
          sourcingId: item.sourcingId!,
          checked: isChecked,
        );
      });
    }
  }

  Future<void> markRoomItemNotPlaced(
    RoomItem item,
    String reason, {
    String note = '',
  }) async {
    item.placed = false;
    item.notPlaced = true;
    item.notPlacedReason = reason;
    notifyListeners();

    if (item.sourcingId != null) {
      await _syncOrQueue('Mark ${item.name} not placed', () async {
        await api.markItemNotPlaced(
          sourcingId: item.sourcingId!,
          reason: reason,
          note: note,
        );
      });
    }
  }

  Future<void> recordOwnerCallStatus(String status) async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.ownerCallStatus = status;
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('Owner call: $status', () async {
        await api.ownerCallStatus(stopId: s.stopId!, status: status);
      });
    }
  }

  Future<void> captureRoomPhoto(String room, PickedPhoto photo) async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.capturedRoomPhotos[room] = true;
    s.roomCapturedPhotoRefs.putIfAbsent(room, () => []).add(photo.localPath);
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('Upload $room photo', () async {
        final res = await api.uploadRoomPhoto(
          stopId: s.stopId!,
          roomName: room,
          base64DataUrl: photo.base64DataUrl,
        );
        final pObj = res['photo'] as Map<String, dynamic>?;
        final remoteUrl = api.resolveUrl(pObj?['url']?.toString());
        if (remoteUrl != null) {
          final list = s.roomCapturedPhotoRefs[room];
          if (list != null) {
            final idx = list.indexOf(photo.localPath);
            if (idx != -1) list[idx] = remoteUrl;
          }
          notifyListeners();
        }
      });
    }
  }

  void removeRoomCapturedPhoto(String room, String ref) {
    final s = currentStopOrNull;
    if (s == null) return;
    final list = s.roomCapturedPhotoRefs[room];
    if (list != null) {
      list.remove(ref);
      if (list.isEmpty) {
        s.capturedRoomPhotos[room] = false;
      }
      notifyListeners();
    }
  }

  void setStopDepartureMeta({String? whatSlowedDown, String? truckSpaceAfter}) {
    final s = currentStopOrNull;
    if (s == null) return;
    if (whatSlowedDown != null) s.whatSlowedDown = whatSlowedDown;
    if (truckSpaceAfter != null) s.truckSpaceAfter = truckSpaceAfter;
    notifyListeners();
  }

  void toggleCl3(String key) {
    final s = currentStopOrNull;
    if (s == null) return;
    s.cl3Checks[key] = !(s.cl3Checks[key] ?? false);
    notifyListeners();
  }

  Future<void> savePropertySecuredPhoto(PickedPhoto photo) async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.propertySecuredPhotoRef = photo.localPath;
    s.cl3Checks['doors_locked'] = true;
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('Upload property secured photo', () async {
        final url = await api.uploadPhotoBase64(photo.base64DataUrl);
        s.propertySecuredPhotoRemoteUrl = url;
        await api.saveStopStep(
          stopId: s.stopId!,
          currentStep: 'leave',
          propertySecuredPhotoUrl: url,
        );
      });
    }
  }

  void signOffStop() {
    final s = currentStopOrNull;
    if (s == null) return;
    s.crewSignoffBy = userName.isNotEmpty ? userName : firstName;
    notifyListeners();

    if (s.stopId != null) {
      final by = s.crewSignoffBy!;
      _syncOrQueue('Crew sign-off', () async {
        await api.saveStopStep(
          stopId: s.stopId!,
          currentStep: 'leave',
          crewSignoffBy: by,
        );
      });
    }
  }

  // ---------- U25: Stylist Sign-Off Before Leave Property ----------

  Future<void> requestStylistSignoff() async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.signoffStatus = 'Waiting';
    s.signoffRequestedAt = DateTime.now();
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('Request stylist sign-off', () async {
        await api.requestStylistSignoff(
          stopId: s.stopId!,
          runId: activeRunId,
        );
      });
    }
    statusToast = 'Finished room photos sent to Stylist for OK';
    notifyListeners();
  }

  Future<void> respondStylistSignoff(String status, {String notes = ''}) async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.signoffStatus = status;
    if (notes.trim().isNotEmpty) {
      s.signoffNotes = notes.trim();
    }
    notifyListeners();

    if (s.stopId != null) {
      await _syncOrQueue('Stylist sign-off: $status', () async {
        await api.respondStylistSignoff(
          stopId: s.stopId!,
          runId: activeRunId,
          status: status,
          notes: notes.trim(),
        );
      });
    }
    statusToast = 'Stylist sign-off updated: $status';
    notifyListeners();
  }

  // ---------- U29: Swap / Add Extra Item from Truck Contents ----------

  Future<void> swapTruckItem({
    required RoomItem oldItem,
    required String newItemName,
    int? truckContentId,
    required String reason,
  }) async {
    final s = currentStopOrNull;
    final cleanNew = newItemName.trim();
    if (s == null || cleanNew.isEmpty) return;

    final oldName = oldItem.name;
    oldItem.placed = true;
    oldItem.notPlaced = false;
    oldItem.notPlacedReason = null;
    notifyListeners();

    await _syncOrQueue('Swap item: $cleanNew', () async {
      await api.swapTruckItem(
        vehicleId: activeVehicleId ?? 0,
        jobId: s.jobId ?? 0,
        jobSourcingId: oldItem.sourcingId,
        oldItemName: oldName,
        newItemName: cleanNew,
        truckContentId: truckContentId,
        roomName: oldItem.room,
        address: s.address,
        reason: reason,
      );
      await loadTruckContents();
    });
    statusToast = 'Swapped "$oldName" → "$cleanNew" & Stylist notified';
    notifyListeners();
  }

  Future<String> addExtraTruckItem({
    required String itemName,
    required String roomName,
    int? truckContentId,
    required String reason,
  }) async {
    final s = currentStopOrNull;
    final cleanName = itemName.trim();
    if (s == null || cleanName.isEmpty) return 'Logged';

    String approvalStatus = reason.toLowerCase().contains('missed on the quote')
        ? 'Approved (No charge)'
        : 'Waiting for approval';

    s.items.add(RoomItem(
      id: 'extra_${DateTime.now().millisecondsSinceEpoch}',
      room: roomName,
      name: cleanName,
      notes: 'Added from truck ($reason)',
      requiredQty: 1,
      placed: true,
      crewNote: 'Added from truck ($reason)',
    ));
    notifyListeners();

    await _syncOrQueue('Add extra item: $cleanName', () async {
      final res = await api.addExtraTruckItem(
        vehicleId: activeVehicleId ?? 0,
        jobId: s.jobId ?? 0,
        truckContentId: truckContentId,
        itemName: cleanName,
        roomName: roomName,
        address: s.address,
        reason: reason,
      );
      if (res['approval_status'] != null) {
        approvalStatus = res['approval_status'].toString();
      }
      await loadTruckContents();
    });
    statusToast = 'Extra item logged ($approvalStatus) & Stylist notified';
    notifyListeners();
    return approvalStatus;
  }

  Future<void> departStop() async {
    final s = currentStopOrNull;
    if (s == null) return;
    s.status = 'Departed';
    final departingStopId = s.stopId;
    final cl3Snapshot = Map<String, bool>.from(s.cl3Checks);
    final slowed = s.whatSlowedDown;
    final spaceAfter = s.truckSpaceAfter;
    final securedUrl = s.propertySecuredPhotoRemoteUrl;
    final signoff = s.crewSignoffBy ?? (userName.isNotEmpty ? userName : firstName);

    final nextIdx = stops.indexWhere((st) => st.status != 'Departed');
    if (nextIdx != -1) {
      activeStopIndex = nextIdx;
      stops[nextIdx].step = StopStep.drive;
      screen = CrewScreen.stopFlow;
    } else {
      screen = CrewScreen.endOfDay;
    }
    notifyListeners();
    _persistRunStage(screen);

    if (departingStopId != null) {
      await _syncOrQueue('Depart ${s.suburb}', () async {
        await api.saveStopStep(
          stopId: departingStopId,
          currentStep: 'done',
          cl3Checks: cl3Snapshot,
          whatSlowedDown: slowed,
          truckSpaceAfter: spaceAfter,
          propertySecuredPhotoUrl: securedUrl,
          crewSignoffBy: signoff,
        );
        await api.updateStopStatus(
          stopId: departingStopId,
          status: 'Departed',
        );
      });
    }
  }

  // ---------- End of Day ----------

  void setTruckReturnStatus(String status) {
    truckReturnStatus = status;
    notifyListeners();
  }

  Future<void> saveTruckReturnPhoto(PickedPhoto photo, {String notes = ''}) async {
    truckReturnPhotoRef = photo.localPath;
    truckReturnNotes = notes;
    truckReturnPhotoSaved = true;
    notifyListeners();

    await _syncOrQueue('Upload truck return photo', () async {
      final uploadedUrl = await api.uploadPhotoBase64(photo.base64DataUrl);
      truckReturnPhotoRemoteUrl = uploadedUrl;
      if (activeVehicleId != null && activeVehicleId! > 0) {
        await api.submitTruckReturnLog(
          runId: activeRunId,
          vehicleId: activeVehicleId!,
          logDateYmd: activeDateYmd,
          photoUrl: uploadedUrl,
          notes: notes,
          status: truckReturnStatus,
        );
      }
    });
  }

  Future<void> endShift() async {
    final nowFormatted = _nowFormatted();
    shiftEnd = nowFormatted;
    screen = CrewScreen.home;
    notifyListeners();

    await _syncOrQueue('End Day clock-out', () async {
      final pos = await DeviceServices.getCurrentLocation();
      final res = await api.endDay(
        shiftId: activeShiftId,
        dateYmd: activeDateYmd,
        lat: pos?.latitude,
        lng: pos?.longitude,
      );
      final shift = res['shift'] as Map<String, dynamic>?;
      if (shift != null && shift['end_time_formatted'] != null) {
        shiftEnd = shift['end_time_formatted'].toString();
        notifyListeners();
      }
    });
  }

  Future<void> reopenShift() async {
    shiftEnd = null;
    notifyListeners();

    await _syncOrQueue('Reopen shift', () async {
      await api.reopenDay(
        shiftId: activeShiftId,
        dateYmd: activeDateYmd,
      );
    });
  }

  // ---------- Problems ----------

  Future<void> submitProblem(
    String type,
    String notes, {
    PickedPhoto? photo,
  }) async {
    final s = currentStopOrNull;
    problems.insert(
      0,
      ProblemReport(
        id: 'p_${DateTime.now().millisecondsSinceEpoch}',
        type: type,
        notes: notes,
        status: offlineMode ? 'Queued Offline' : 'Sent to Dispatch',
        timestamp: _nowFormatted(),
        photoRef: photo?.localPath,
      ),
    );
    notifyListeners();

    await _syncOrQueue('Report problem: $type', () async {
      String? remotePhotoUrl;
      if (photo != null) {
        remotePhotoUrl = await api.uploadPhotoBase64(photo.base64DataUrl);
      }
      await api.reportProblem(
        runId: activeRunId,
        stopId: s?.stopId,
        jobId: s?.jobId,
        problemType: type,
        notes: notes,
        photoUrl: remotePhotoUrl,
      );
    });
  }

  Future<void> _sendTelemetryPing(String eventType) async {
    if (offlineMode) return;
    final pos = await DeviceServices.getCurrentLocation();
    await api.pingLocation(
      eventType: eventType,
      runId: activeRunId,
      stopId: currentStopOrNull?.stopId,
      jobId: currentStopOrNull?.jobId,
      lat: pos?.latitude,
      lng: pos?.longitude,
      accuracy: pos?.accuracy,
    );
  }

  // ---------- Progress Calculation ----------

  int get totalTasks {
    int t = warehouseItems.length + 1 + 1; // load items + cl1 + end of day
    for (final p in pickups) {
      t += p.items.length;
    }
    for (final s in stops) {
      t += s.items.length + 1;
    }
    return t;
  }

  int get doneTasks {
    int d = warehouseItems.where((w) => w.isResolved).length;
    if (leftWarehouse) d++;
    for (final p in pickups) {
      d += p.items.where((i) => i.collected || i.notThere || p.completed || p.skipped).length;
    }
    for (final s in stops) {
      d += s.items.where((i) => i.placed || i.notPlaced || s.status == 'Departed').length;
      if (s.status == 'Departed') d++;
    }
    if (shiftEnd != null) d++;
    return d;
  }

  double get progressPct {
    if (shiftEnd != null) return 1.0;
    if (totalTasks == 0) return 0.0;
    return (doneTasks / totalTasks).clamp(0.0, 0.99);
  }

  bool get allStopsDone =>
      stops.isNotEmpty && stops.every((s) => s.status == 'Departed');

  int get completedJobsCount => stops.where((s) => s.status == 'Departed').length;

  BigActionSpec computeNextBigAction() {
    if (shiftEnd != null) {
      return BigActionSpec(
        label: 'Shift Complete — View Summary',
        subtitle: 'All ${stops.length} jobs completed · Clocked out at $shiftEnd',
        onTap: () => go(CrewScreen.dayOverview),
      );
    }
    if (stops.isEmpty && pickups.isEmpty && warehouseItems.isEmpty) {
      return BigActionSpec(
        label: 'Refresh Assigned Runs',
        subtitle: 'No truck run assigned for $activeDateYmd yet',
        onTap: loadRunForActiveDate,
        isCobalt: true,
      );
    }
    if (!leftWarehouse && !truckContentsChecked && activeTruckContents.isNotEmpty) {
      return BigActionSpec(
        label: 'Check the Truck (${activeTruckContents.length} on board)',
        subtitle: truckContentsBadge,
        onTap: () => go(CrewScreen.checkTruck),
        isCobalt: true,
      );
    }
    if (!allWarehouseLoaded) {
      final left = warehouseItems.where((w) => !w.isResolved).length;
      return BigActionSpec(
        label: 'Start Loading Truck',
        subtitle: '$left warehouse item${left == 1 ? '' : 's'} remaining in reverse stop order',
        onTap: () => go(CrewScreen.loadTruck),
      );
    }
    if (!leftWarehouse) {
      return BigActionSpec(
        label: 'Complete Checklist 1',
        subtitle: 'Verify straps, truck photo & access before leaving warehouse',
        onTap: () => go(CrewScreen.checklist1),
        isGold: true,
      );
    }
    if (!allPickupsDone && currentPickup != null) {
      return BigActionSpec(
        label: 'Continue Pickup Stop',
        subtitle: currentPickup!.address,
        onTap: () => go(CrewScreen.pickupFlow),
        isCobalt: true,
      );
    }
    if (hasStops && !allStopsDone) {
      final s = currentStop;
      return BigActionSpec(
        label: s.status == 'Arrived'
            ? 'Resume ${s.suburb} (${s.type})'
            : 'Drive to ${s.suburb}',
        subtitle: '${s.address} · ETA ${s.eta}',
        onTap: () => go(CrewScreen.stopFlow),
        isCobalt: s.status != 'Arrived',
      );
    }
    return BigActionSpec(
      label: 'End Shift & Truck Return',
      subtitle: 'Take final truck return photo to clock out',
      onTap: () => go(CrewScreen.endOfDay),
    );
  }

  // ---------- Parsing Helpers ----------

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  static bool _toBool(dynamic v) {
    return v == true || v == 1 || v == '1' || v == 'true';
  }

  static String _nonEmpty(String? v, String fallback) {
    final t = v?.trim() ?? '';
    return t.isEmpty ? fallback : t;
  }

  static String _buildItemDisplayName(Map<String, dynamic> it) {
    final alloc = (it['allocated_piece_name'] ?? '').toString().trim();
    final base = (it['item_name'] ?? 'Item').toString().trim();
    if (alloc.isNotEmpty && alloc.toLowerCase() != base.toLowerCase()) {
      return alloc;
    }
    return base.isNotEmpty ? base : 'Staging Item';
  }

  static String? _formatDimensions(Map<String, dynamic> it) {
    final w = it['width_cm']?.toString().trim() ?? '';
    final d = it['depth_cm']?.toString().trim() ?? '';
    final h = it['height_cm']?.toString().trim() ?? '';
    final parts = [w, d, h].where((p) => p.isNotEmpty).toList();
    if (parts.isNotEmpty) return parts.join(' × ');
    final m = it['measurement']?.toString().trim() ?? '';
    if (m.isNotEmpty) return m;
    final pd = it['piece_dimensions']?.toString().trim() ?? '';
    return pd.isNotEmpty ? pd : null;
  }

  static String _extractSuburb(String address) {
    final parts = address.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      // e.g. "42 Bayside Rd, Brighton VIC 3186" -> "Brighton"
      final second = parts[1].replaceAll(RegExp(r'\b(VIC|NSW|QLD|SA|WA|TAS|NT|ACT)\b', caseSensitive: false), '');
      final cleaned = second.replaceAll(RegExp(r'\b\d{4}\b'), '').trim();
      if (cleaned.isNotEmpty) return cleaned;
    }
    return parts.isNotEmpty ? parts.first : 'Property';
  }

  static String? _extractKeysafeCode(String raw) {
    final m = RegExp(r'\b(\d{3,6}[A-Za-z#*]?)(\b|$)').firstMatch(raw);
    if (m == null) return null;
    final code = m.group(1) ?? '';
    if (code.length == 4 && RegExp(r'^\d{4}$').hasMatch(code)) {
      return code.split('').join(' ');
    }
    return code;
  }

  static String _formatTimeShort(String? dt) {
    if (dt == null || dt.trim().isEmpty) return 'Just now';
    final parsed = DateTime.tryParse(dt.replaceFirst(' ', 'T'));
    if (parsed == null) return dt;
    return _formatDateTimeClock(parsed);
  }

  static String _nowFormatted() => _formatDateTimeClock(DateTime.now());

  static String _formatDateTimeClock(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$min $ampm';
  }
}

class CrewStateScope extends InheritedNotifier<CrewState> {
  const CrewStateScope({
    super.key,
    required CrewState state,
    required super.child,
  }) : super(notifier: state);

  static CrewState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CrewStateScope>();
    assert(scope != null, 'No CrewStateScope found in context');
    return scope!.notifier!;
  }
}
