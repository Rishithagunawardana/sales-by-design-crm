import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;

  ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  @override
  String toString() => message;
}

/// Session-aware HTTP client for the Sales by Design PHP backend:
/// - /api/crew_app.php
/// - /api/upload.php
/// - /api/shifts.php
/// - /api/damage.php
/// - /api/truck_logs.php
class SbdApiClient {
  static const String _prefBaseUrl = 'sbd_api_base_url';
  static const String _prefLiveMigrated = 'sbd_migrated_live_portal_v1';
  static const String _prefSessionCookie = 'sbd_php_session_cookie';
  static const String _prefSavedEmail = 'sbd_saved_email';
  static const String _prefSavedPassword = 'sbd_saved_password';
  static const String _prefBiometricEnabled = 'sbd_biometric_enabled';

  /// Live Sales by Design production portal URL.
  static const String defaultLiveBaseUrl =
      'https://portal.salebydesignhomes.com.au';

  /// Browser-compatible User-Agent so production nginx/WAF accepts API & image requests.
  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36 SBDCrewApp/1.0';

  String _baseUrl = defaultLiveBaseUrl;
  String? _sessionCookie;
  final http.Client _http = http.Client();

  String get baseUrl => _baseUrl;
  String? get sessionCookie => _sessionCookie;
  bool get hasSessionCookie => _sessionCookie != null && _sessionCookie!.isNotEmpty;

  Map<String, String> get authImageHeaders => {
        'User-Agent': _userAgent,
        if (hasSessionCookie) 'Cookie': _sessionCookie!,
      };

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final migrated = prefs.getBool(_prefLiveMigrated) ?? false;
    final savedUrl = prefs.getString(_prefBaseUrl);

    if (!migrated) {
      await prefs.setBool(_prefLiveMigrated, true);
      if (savedUrl == null ||
          savedUrl.contains('localhost') ||
          savedUrl.contains('10.0.2.2') ||
          savedUrl.contains('127.0.0.1')) {
        _baseUrl = defaultLiveBaseUrl;
        await prefs.setString(_prefBaseUrl, _baseUrl);
        await prefs.remove(_prefSessionCookie);
        _sessionCookie = null;
        return;
      }
    }

    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      _baseUrl = _normalizeBaseUrl(savedUrl);
    }
    _sessionCookie = prefs.getString(_prefSessionCookie);
  }

  String _normalizeBaseUrl(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return defaultLiveBaseUrl;
    if (!s.startsWith('http://') && !s.startsWith('https://')) {
      s = 'https://$s';
    }
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  Future<void> setBaseUrl(String url) async {
    final normalized = _normalizeBaseUrl(url);
    final changed = normalized != _baseUrl;
    _baseUrl = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefBaseUrl, _baseUrl);
    if (changed) {
      await clearSession();
    }
  }

  Future<void> saveCredentials({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefSavedEmail, email);
    await prefs.setString(_prefSavedPassword, password);
    await prefs.setBool(_prefBiometricEnabled, true);
  }

  Future<Map<String, dynamic>> getSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'email': prefs.getString(_prefSavedEmail) ?? '',
      'password': prefs.getString(_prefSavedPassword) ?? '',
      'biometricEnabled': prefs.getBool(_prefBiometricEnabled) ?? false,
    };
  }

  Future<void> clearSession() async {
    _sessionCookie = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefSessionCookie);
  }

  /// Resolves relative backend upload URLs (e.g. `/uploads/photo_1.jpg`) to full URLs.
  String? resolveUrl(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('data:') ||
        trimmed.startsWith('file://') ||
        trimmed.startsWith('/data/') ||
        trimmed.startsWith('/storage/')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$_baseUrl$trimmed';
    }
    return '$_baseUrl/$trimmed';
  }

  Future<void> _captureCookies(http.Response res) async {
    final rawCookie = res.headers['set-cookie'];
    if (rawCookie == null || rawCookie.isEmpty) return;
    final match =
        RegExp(r'PHPSESSID=[^;,\s]+', caseSensitive: false).firstMatch(rawCookie);
    if (match != null) {
      _sessionCookie = match.group(0);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefSessionCookie, _sessionCookie!);
    }
  }

  Map<String, String> _headers({bool jsonContent = true}) {
    final h = <String, String>{
      'Accept': 'application/json',
      'User-Agent': _userAgent,
      'X-Requested-With': 'XMLHttpRequest',
    };
    if (jsonContent) {
      h['Content-Type'] = 'application/json; charset=utf-8';
    }
    if (_sessionCookie != null && _sessionCookie!.isNotEmpty) {
      h['Cookie'] = _sessionCookie!;
    }
    return h;
  }

  Future<Map<String, dynamic>> _getJson(String pathAndQuery) async {
    final uri = Uri.parse('$_baseUrl$pathAndQuery');
    try {
      final res = await _http
          .get(uri, headers: _headers(jsonContent: false))
          .timeout(const Duration(seconds: 15));
      await _captureCookies(res);
      return _decodeResponse(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Server timed out ($_baseUrl). Check your connection or Server URL.',
        isNetworkError: true,
      );
    } catch (e) {
      throw ApiException(
        'Cannot reach backend at $_baseUrl',
        isNetworkError: true,
      );
    }
  }

  Future<Map<String, dynamic>> _postJson(
    String pathAndQuery,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$_baseUrl$pathAndQuery');
    try {
      final res = await _http
          .post(
            uri,
            headers: _headers(jsonContent: true),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));
      await _captureCookies(res);
      return _decodeResponse(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Request timed out ($_baseUrl).',
        isNetworkError: true,
      );
    } catch (e) {
      throw ApiException(
        'Cannot reach backend at $_baseUrl',
        isNetworkError: true,
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response res) {
    dynamic parsed;
    try {
      parsed = jsonDecode(res.body);
    } catch (_) {
      throw ApiException(
        'Server returned non-JSON response (HTTP ${res.statusCode}). Check Server URL.',
        statusCode: res.statusCode,
      );
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (parsed is Map<String, dynamic>) return parsed;
      return {'data': parsed};
    }

    final errMsg = (parsed is Map && parsed['error'] != null)
        ? parsed['error'].toString()
        : 'Request failed (HTTP ${res.statusCode})';
    throw ApiException(errMsg, statusCode: res.statusCode);
  }

  /// Checks whether the PHP crew API is reachable at the configured URL.
  Future<bool> testConnection() async {
    try {
      await _getJson('/api/crew_app.php?action=me');
      return true;
    } on ApiException catch (e) {
      // 401 Unauthorized means the PHP backend IS alive & reachable!
      return e.statusCode == 401;
    }
  }

  // ---------- Auth ----------

  Future<Map<String, dynamic>> login(String email, String password) {
    return _postJson('/api/crew_app.php?action=login', {
      'email': email.trim(),
      'password': password,
    });
  }

  Future<Map<String, dynamic>> me() {
    return _getJson('/api/crew_app.php?action=me');
  }

  Future<void> logout() async {
    try {
      await _postJson('/api/crew_app.php?action=logout', {});
    } catch (_) {}
    await clearSession();
  }

  // ---------- Runs, Jobs & Schedule ----------

  Future<Map<String, dynamic>> getJobs(String dateYmd) {
    return _getJson('/api/crew_app.php?action=jobs&date=$dateYmd');
  }

  Future<Map<String, dynamic>> getWeek(String fromYmd, {int days = 7}) {
    return _getJson('/api/crew_app.php?action=week&from=$fromYmd&days=$days');
  }

  // ---------- Warehouse Load-Out & Checklist 1 ----------

  Future<Map<String, dynamic>> toggleWarehouseLoad({
    required int sourcingId,
    int? loadedQuantity,
    bool increment = false,
  }) {
    final payload = <String, dynamic>{'sourcing_id': sourcingId};
    if (loadedQuantity != null) {
      payload['loaded_quantity'] = loadedQuantity;
    } else if (increment) {
      payload['step'] = 'increment';
    }
    return _postJson('/api/crew_app.php?action=toggle-warehouse-load', payload);
  }

  Future<Map<String, dynamic>> recordFit({
    required int sourcingId,
    required String fitResult,
    String? fitNote,
    String? fitPhotoUrl,
  }) {
    return _postJson('/api/crew_app.php?action=record-fit', {
      'sourcing_id': sourcingId,
      'fit_result': fitResult,
      if (fitNote != null && fitNote.isNotEmpty) 'fit_note': fitNote,
      if (fitPhotoUrl != null && fitPhotoUrl.isNotEmpty)
        'fit_photo_url': fitPhotoUrl,
    });
  }

  Future<Map<String, dynamic>> saveCl1Progress({
    required int runId,
    required Map<String, bool> checks,
    String? loadedTruckPhotoUrl,
  }) {
    return _postJson('/api/crew_app.php?action=save-cl1-progress', {
      'run_id': runId,
      'cl1_checks': checks,
      if (loadedTruckPhotoUrl != null && loadedTruckPhotoUrl.isNotEmpty)
        'loaded_truck_photo_url': loadedTruckPhotoUrl,
    });
  }

  Future<Map<String, dynamic>> leaveWarehouse({
    required int runId,
    required Map<String, bool> checks,
    String? loadedTruckPhotoUrl,
    int? durationSeconds,
    double? lat,
    double? lng,
  }) {
    return _postJson('/api/crew_app.php?action=leave-warehouse', {
      'run_id': runId,
      'cl1_checks': checks,
      if (loadedTruckPhotoUrl != null && loadedTruckPhotoUrl.isNotEmpty)
        'loaded_truck_photo_url': loadedTruckPhotoUrl,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    });
  }

  // ---------- Pickups ----------

  Future<Map<String, dynamic>> updatePickupStatus({
    required int pickupId,
    required String status, // 'Arrived' | 'Completed' | 'Skipped'
    String? skipReason,
  }) {
    return _postJson('/api/crew_app.php?action=pickup-status', {
      'pickup_id': pickupId,
      'status': status,
      if (skipReason != null && skipReason.isNotEmpty)
        'skip_reason': skipReason,
    });
  }

  Future<Map<String, dynamic>> togglePickupItem({
    required int sourcingId,
    required bool collected,
    bool notThere = false,
  }) {
    return _postJson('/api/crew_app.php?action=toggle-pickup-item', {
      'sourcing_id': sourcingId,
      'collected': collected ? 1 : 0,
      'not_there': notThere ? 1 : 0,
    });
  }

  // ---------- Stop Flow & Rooms ----------

  Future<Map<String, dynamic>> updateStopStatus({
    required int stopId,
    required String status, // 'Arrived' | 'Departed'
    double? lat,
    double? lng,
    double? accuracy,
  }) {
    return _postJson('/api/crew_app.php?action=stop-status', {
      'stop_id': stopId,
      'status': status,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (accuracy != null) 'accuracy': accuracy,
    });
  }

  Future<Map<String, dynamic>> saveStopStep({
    required int stopId,
    required String currentStep,
    String? accessResult,
    Map<String, dynamic>? cl2Checks,
    Map<String, dynamic>? cl3Checks,
    String? whatSlowedDown,
    String? truckSpaceAfter,
    String? propertySecuredPhotoUrl,
    String? crewSignoffBy,
  }) {
    return _postJson('/api/crew_app.php?action=save-stop-step', {
      'stop_id': stopId,
      'current_step': currentStep,
      if (accessResult != null) 'access_result': accessResult,
      if (cl2Checks != null) 'cl2_checks': cl2Checks,
      if (cl3Checks != null) 'cl3_checks': cl3Checks,
      if (whatSlowedDown != null && whatSlowedDown.isNotEmpty)
        'what_slowed_down': whatSlowedDown,
      if (truckSpaceAfter != null && truckSpaceAfter.isNotEmpty)
        'truck_space_after': truckSpaceAfter,
      if (propertySecuredPhotoUrl != null && propertySecuredPhotoUrl.isNotEmpty)
        'property_secured_photo_url': propertySecuredPhotoUrl,
      if (crewSignoffBy != null && crewSignoffBy.isNotEmpty)
        'crew_signoff_by': crewSignoffBy,
    });
  }

  Future<Map<String, dynamic>> saveRunStage({
    required int runId,
    required String currentStage,
    int? activeStopId,
    int? activePickupId,
  }) {
    return _postJson('/api/crew_app.php?action=save-run-stage', {
      'run_id': runId,
      'current_stage': currentStage,
      if (activeStopId != null) 'active_stop_id': activeStopId,
      if (activePickupId != null) 'active_pickup_id': activePickupId,
    });
  }

  Future<Map<String, dynamic>> savePickupOvernightChoice({
    required int pickupId,
    int? runId,
    int? vehicleId,
    required String choice, // 'packed_back' | 'stay_on_truck' | 'unload_warehouse'
  }) {
    return _postJson('/api/crew_app.php?action=pickup-overnight-choice', {
      'pickup_id': pickupId,
      if (runId != null) 'run_id': runId,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      'choice': choice,
    });
  }

  Future<Map<String, dynamic>> ackCrewNote({
    required int sourcingId,
    String? reply,
  }) {
    return _postJson('/api/crew_app.php?action=ack-crew-note', {
      'sourcing_id': sourcingId,
      if (reply != null && reply.trim().isNotEmpty) 'reply': reply.trim(),
    });
  }

  Future<Map<String, dynamic>> toggleItemPlaced({
    required int stopId,
    required int sourcingId,
    required bool checked,
  }) {
    return _postJson('/api/crew_app.php?action=item-check', {
      'stop_id': stopId,
      'sourcing_id': sourcingId,
      'checked': checked ? 1 : 0,
    });
  }

  Future<Map<String, dynamic>> markItemNotPlaced({
    required int sourcingId,
    required String reason,
    String? note,
  }) {
    return _postJson('/api/crew_app.php?action=mark-item-not-placed', {
      'sourcing_id': sourcingId,
      'reason': reason,
      if (note != null && note.isNotEmpty) 'note': note,
    });
  }

  Future<Map<String, dynamic>> ownerCallStatus({
    int? stopId,
    int? pickupId,
    required String status,
  }) {
    return _postJson('/api/crew_app.php?action=owner-call-status', {
      if (stopId != null) 'stop_id': stopId,
      if (pickupId != null) 'pickup_id': pickupId,
      'status': status,
    });
  }

  // ---------- Photos & Uploads ----------

  Future<String> uploadPhotoBase64(String base64DataUrl) async {
    final res = await _postJson('/api/upload.php', {
      'photo_base64': base64DataUrl,
    });
    final url = res['url']?.toString();
    if (url == null || url.isEmpty) {
      throw ApiException('Upload succeeded without a photo URL');
    }
    return url;
  }

  Future<Map<String, dynamic>> uploadRoomPhoto({
    required int stopId,
    required String roomName,
    required String base64DataUrl,
  }) {
    return _postJson('/api/crew_app.php?action=upload-room-photo', {
      'stop_id': stopId,
      'room_name': roomName,
      'photo_base64': base64DataUrl,
    });
  }

  // ---------- Damage, Problems & Leader ----------

  Future<Map<String, dynamic>> createDamageLog({
    required int jobId,
    int? runId,
    int? stopId,
    required String damageType,
    required String roomName,
    required String description,
    required String photoBase64,
    double? lat,
    double? lng,
  }) {
    return _postJson('/api/damage.php?action=create', {
      'job_id': jobId,
      if (runId != null) 'run_id': runId,
      if (stopId != null) 'stop_id': stopId,
      'damage_type': damageType,
      'room_name': roomName,
      'description': description,
      'photo_base64': photoBase64,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    });
  }

  Future<Map<String, dynamic>> reportProblem({
    int? runId,
    int? stopId,
    int? jobId,
    int? sourcingId,
    required String problemType,
    required String notes,
    String? photoUrl,
  }) {
    return _postJson('/api/crew_app.php?action=report-problem', {
      if (runId != null) 'run_id': runId,
      if (stopId != null) 'stop_id': stopId,
      if (jobId != null) 'job_id': jobId,
      if (sourcingId != null) 'sourcing_id': sourcingId,
      'problem_type': problemType,
      'notes': notes,
      if (photoUrl != null && photoUrl.isNotEmpty) 'photo_url': photoUrl,
    });
  }

  Future<Map<String, dynamic>> takeOverLeader(int runId) {
    return _postJson('/api/crew_app.php?action=take-over-leader', {
      'run_id': runId,
    });
  }

  // ---------- Shifts & Truck Return ----------

  Future<Map<String, dynamic>> startDay({
    required String dateYmd,
    double? lat,
    double? lng,
    String? startPhotoUrl,
  }) {
    return _postJson('/api/shifts.php?action=start-day', {
      'date': dateYmd,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (startPhotoUrl != null && startPhotoUrl.isNotEmpty) ...{
        'start_photo_url': startPhotoUrl,
        'photo_url': startPhotoUrl,
      },
    });
  }

  Future<Map<String, dynamic>> endDay({
    int? shiftId,
    required String dateYmd,
    double? lat,
    double? lng,
  }) {
    return _postJson('/api/shifts.php?action=end-day', {
      if (shiftId != null) 'shift_id': shiftId,
      'date': dateYmd,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    });
  }

  Future<Map<String, dynamic>> reopenDay({
    int? shiftId,
    required String dateYmd,
  }) {
    return _postJson('/api/shifts.php?action=reopen-day', {
      if (shiftId != null) 'shift_id': shiftId,
      'date': dateYmd,
    });
  }

  // ---------- U16: Live Truck Contents ----------

  Future<Map<String, dynamic>> getTruckContents({
    required int vehicleId,
    int? runId,
  }) {
    final q = '/api/truck_contents.php?action=get&vehicle_id=$vehicleId'
        '${runId != null ? '&run_id=$runId' : ''}';
    return _getJson(q);
  }

  Future<Map<String, dynamic>> unloadTruckGroup({
    required int vehicleId,
    required List<int> ids,
  }) {
    return _postJson('/api/truck_contents.php?action=unload-group', {
      'vehicle_id': vehicleId,
      'ids': ids,
    });
  }

  Future<Map<String, dynamic>> reportTruckMissing({
    required int truckContentId,
    required int vehicleId,
    required bool atWarehouse,
  }) {
    return _postJson('/api/truck_contents.php?action=report-missing', {
      'truck_content_id': truckContentId,
      'vehicle_id': vehicleId,
      'at_warehouse': atWarehouse ? 1 : 0,
    });
  }

  Future<Map<String, dynamic>> reportTruckExtra({
    required int vehicleId,
    required String itemName,
  }) {
    return _postJson('/api/truck_contents.php?action=report-extra', {
      'vehicle_id': vehicleId,
      'item_name': itemName,
    });
  }

  // ---------- U29: Swap / Add Extra Item from Truck Contents ----------

  Future<Map<String, dynamic>> swapTruckItem({
    required int vehicleId,
    required int jobId,
    int? jobSourcingId,
    required String oldItemName,
    required String newItemName,
    int? truckContentId,
    required String roomName,
    required String address,
    required String reason,
  }) {
    return _postJson('/api/truck_contents.php?action=swap-item', {
      'vehicle_id': vehicleId,
      'job_id': jobId,
      if (jobSourcingId != null) 'job_sourcing_id': jobSourcingId,
      'old_item_name': oldItemName,
      'new_item_name': newItemName,
      if (truckContentId != null) 'truck_content_id': truckContentId,
      'room_name': roomName,
      'address': address,
      'reason': reason,
    });
  }

  Future<Map<String, dynamic>> addExtraTruckItem({
    required int vehicleId,
    required int jobId,
    int? truckContentId,
    required String itemName,
    required String roomName,
    required String address,
    required String reason,
  }) {
    return _postJson('/api/truck_contents.php?action=add-extra-item', {
      'vehicle_id': vehicleId,
      'job_id': jobId,
      if (truckContentId != null) 'truck_content_id': truckContentId,
      'item_name': itemName,
      'room_name': roomName,
      'address': address,
      'reason': reason,
    });
  }

  // ---------- U25: Stylist Sign-Off Before Leave Property ----------

  Future<Map<String, dynamic>> requestStylistSignoff({
    required int stopId,
    int? runId,
  }) {
    return _postJson('/api/logistics.php?action=request-stylist-signoff', {
      'stop_id': stopId,
      if (runId != null) 'run_id': runId,
    });
  }

  Future<Map<String, dynamic>> respondStylistSignoff({
    required int stopId,
    int? runId,
    required String status, // 'Approved' | 'Fixes Requested' | 'Left without sign-off'
    String notes = '',
  }) {
    return _postJson('/api/logistics.php?action=stylist-signoff-response', {
      'stop_id': stopId,
      if (runId != null) 'run_id': runId,
      'status': status,
      if (notes.isNotEmpty) 'notes': notes,
    });
  }

  // ---------- U18 & U19: Logistics (Can't Get In & Leader Takeover) ----------

  Future<Map<String, dynamic>> cantGetIn({
    required int stopId,
    int? runId,
    required String reason,
    required String outcome,
    int minutesWaited = 0,
  }) {
    return _postJson('/api/logistics.php?action=cant-get-in', {
      'stop_id': stopId,
      if (runId != null) 'run_id': runId,
      'reason': reason,
      'outcome': outcome,
      'minutes_waited': minutesWaited,
    });
  }

  Future<Map<String, dynamic>> updateLeader({
    required int runId,
    required int truckLeaderId,
    required String reason,
  }) {
    return _postJson('/api/logistics.php?action=update-leader', {
      'run_id': runId,
      'truck_leader_id': truckLeaderId,
      'reason': reason,
    });
  }

  // ---------- E20: Damage Stop Checked ----------

  Future<Map<String, dynamic>> markDamageChecked({
    required int stopId,
    required String phase, // 'pre' | 'post'
  }) {
    return _postJson('/api/damage.php?action=mark-stop-checked', {
      'stop_id': stopId,
      'phase': phase,
    });
  }

  Future<Map<String, dynamic>> submitTruckReturnLog({
    int? runId,
    required int vehicleId,
    required String logDateYmd,
    required String photoUrl,
    String notes = '',
    String status = 'Empty Return',
  }) {
    return _postJson('/api/truck_logs.php', {
      if (runId != null) 'run_id': runId,
      'vehicle_id': vehicleId,
      'log_date': logDateYmd,
      'photo_url': photoUrl,
      'notes': notes,
      'status': status,
    });
  }

  Future<void> pingLocation({
    required String eventType,
    int? runId,
    int? stopId,
    int? jobId,
    double? lat,
    double? lng,
    double? accuracy,
  }) async {
    try {
      await _postJson('/api/crew_app.php?action=ping-location', {
        'event_type': eventType,
        if (runId != null) 'run_id': runId,
        if (stopId != null) 'stop_id': stopId,
        if (jobId != null) 'job_id': jobId,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (accuracy != null) 'accuracy': accuracy,
      });
    } catch (_) {
      // Telemetry is best-effort
    }
  }

  Future<Map<String, dynamic>> _postMultipart(
    String pathAndQuery, {
    required Map<String, String> fields,
    required Map<String, String> filePaths,
  }) async {
    final uri = Uri.parse('$_baseUrl$pathAndQuery');
    try {
      final req = http.MultipartRequest('POST', uri);
      req.headers.addAll(_headers(jsonContent: false));
      req.fields.addAll(fields);
      for (final entry in filePaths.entries) {
        req.files.add(await http.MultipartFile.fromPath(entry.key, entry.value));
      }
      final streamed = await _http.send(req).timeout(const Duration(seconds: 45));
      final res = await http.Response.fromStream(streamed);
      await _captureCookies(res);
      return _decodeResponse(res);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Upload timed out ($_baseUrl).',
        isNetworkError: true,
      );
    } catch (e) {
      throw ApiException(
        'Cannot reach backend at $_baseUrl',
        isNetworkError: true,
      );
    }
  }

  // U43: Upload Clean up photo (Entry or Main Room)
  Future<String> uploadCleanupPhoto({
    required int stopId,
    required String filePath,
  }) async {
    final res = await _postMultipart(
      '/api/logistics.php?action=upload-cleanup-photo',
      fields: {'stop_id': '$stopId'},
      filePaths: {'photo': filePath},
    );
    final url = res['photo_url']?.toString();
    if (url == null || url.isEmpty) {
      throw ApiException('Cleanup photo upload succeeded without a photo URL');
    }
    return url;
  }

  // U43: Save Clean up done before leaving property
  Future<Map<String, dynamic>> saveCleanup({
    required int stopId,
    required bool rubbish,
    required bool protection,
    required bool vacuum,
    required bool vacuumSkipped,
    String skipReason = '',
    required String photoUrl,
  }) {
    return _postJson('/api/logistics.php?action=save-cleanup', {
      'stop_id': stopId,
      'cleanup_rubbish': rubbish,
      'cleanup_protection': protection,
      'cleanup_vacuum': vacuum,
      'cleanup_vacuum_skipped': vacuumSkipped,
      'cleanup_skip_reason': skipReason,
      'cleanup_photo_url': photoUrl,
    });
  }

  // U44: Written "No damage" arrival note (no one-tap)
  Future<Map<String, dynamic>> u44NoDamageArrival({
    required int stopId,
    required String note,
    double? lat,
    double? lng,
  }) {
    return _postJson('/api/logistics.php?action=u44-no-damage-arrival', {
      'stop_id': stopId,
      'note': note,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    });
  }

  // U44: Truck Leader leaving no-damage sign-off
  Future<Map<String, dynamic>> u44NoDamageLeaving({
    required int stopId,
    double? lat,
    double? lng,
  }) {
    return _postJson('/api/logistics.php?action=u44-no-damage-leaving', {
      'stop_id': stopId,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    });
  }

  // U44: Log 2-photo Damage or Not Clean issue (arrival or leaving)
  Future<Map<String, dynamic>> u44LogIssue({
    required int stopId,
    int? jobId,
    required String stage, // 'arrival' | 'leaving'
    required String issueKind, // 'damage' | 'not_clean'
    required String roomName,
    required String note,
    required String closeupPath,
    required String widePath,
  }) {
    return _postMultipart(
      '/api/logistics.php?action=u44-log-issue',
      fields: {
        'stop_id': '$stopId',
        'job_id': '${jobId ?? 0}',
        'stage': stage,
        'issue_kind': issueKind,
        'room_name': roomName,
        'note': note,
      },
      filePaths: {
        'closeup_photo': closeupPath,
        'wide_photo': widePath,
      },
    );
  }
}
