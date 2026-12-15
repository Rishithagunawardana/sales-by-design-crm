enum CrewScreen {
  login,
  home,
  checkTruck,
  jobSheet,
  dayOverview,
  loadTruck,
  checklist1,
  pickupFlow,
  stopFlow,
  endOfDay,
}

class TruckContentItem {
  final String id;
  final int? contentId;
  final String name;
  final int qty;
  final String role; // 'keep' | 'reject'
  final String destination;
  final String group; // 'for_today' | 'move_other_truck' | 'unload_first' | 'stays_on'
  final String? photoUrl;
  final String? targetTruckName;
  bool unloaded;
  bool missing;

  TruckContentItem({
    required this.id,
    this.contentId,
    required this.name,
    required this.qty,
    required this.role,
    required this.destination,
    required this.group,
    this.photoUrl,
    this.targetTruckName,
    this.unloaded = false,
    this.missing = false,
  });
}

enum StopStep {
  drive,
  arrive,
  rooms,
  camera,
  leave,
}

class WarehouseItem {
  final String id;
  final int? sourcingId;
  final int? jobId;
  final String name;
  final String bay;
  final String stopLabel;
  final String room;
  final int requiredQty;
  int loadedQty;
  final String categoryIcon;
  final String? imageUrl;
  final String? dimensions;
  String? fitResult;
  final bool updatedAfterRun;

  WarehouseItem({
    required this.id,
    this.sourcingId,
    this.jobId,
    required this.name,
    required this.bay,
    required this.stopLabel,
    required this.room,
    required this.requiredQty,
    this.loadedQty = 0,
    this.categoryIcon = 'chair',
    this.imageUrl,
    this.dimensions,
    this.fitResult,
    this.updatedAfterRun = false,
  });

  bool get isFullyLoaded => loadedQty >= requiredQty;
  bool get isPartial => loadedQty > 0 && loadedQty < requiredQty;
  bool get isResolved => isFullyLoaded || fitResult == "Didn't fit";
}

class PickupItem {
  final String id;
  final int? sourcingId;
  final String name;
  final String roomName;
  final int qty;
  final String? imageUrl;
  bool collected;
  bool notThere;

  PickupItem({
    required this.id,
    this.sourcingId,
    required this.name,
    this.roomName = '',
    required this.qty,
    this.imageUrl,
    this.collected = false,
    this.notThere = false,
  });
}

class PickupStop {
  final String id;
  final int? pickupId;
  final int? jobId;
  final String title;
  final String address;
  final String contactName;
  final String phone;
  String accessDetails;
  String accessDetailsMasked;
  bool hasKeysafeCode;
  bool arrived;
  String? arrivedAt;
  bool completed;
  bool skipped;
  bool isFutureJob;
  String? jobInstallDate;
  String? crewOvernightChoice; // 'stay_on_truck' | 'unload_warehouse'
  final List<PickupItem> items;

  PickupStop({
    required this.id,
    this.pickupId,
    this.jobId,
    required this.title,
    required this.address,
    required this.contactName,
    required this.phone,
    this.accessDetails = '',
    this.accessDetailsMasked = '',
    this.hasKeysafeCode = false,
    this.arrived = false,
    this.arrivedAt,
    this.completed = false,
    this.skipped = false,
    this.isFutureJob = false,
    this.jobInstallDate,
    this.crewOvernightChoice,
    required this.items,
  });
}

class RoomItem {
  final String id;
  final int? sourcingId;
  final String room;
  final String name;
  final String notes;
  final int requiredQty;
  final String? imageUrl;
  final String? dimensions;
  final String? crewNote;
  bool crewNoteAcked;
  String? crewNoteReply;
  bool placed;
  bool notPlaced;
  String? notPlacedReason;
  String? placedBy;

  RoomItem({
    required this.id,
    this.sourcingId,
    required this.room,
    required this.name,
    required this.notes,
    this.requiredQty = 1,
    this.imageUrl,
    this.dimensions,
    this.crewNote,
    this.crewNoteAcked = false,
    this.crewNoteReply,
    this.placed = false,
    this.notPlaced = false,
    this.notPlacedReason,
    this.placedBy,
  });
}

class RoomPhotoRef {
  final String roomName;
  final List<String> beforePhotos;
  final String? layoutPhotoUrl;
  final String? layoutPhotoNote;
  final String? description;
  final String? clientNotes;
  final String? internalNotes;

  RoomPhotoRef({
    required this.roomName,
    this.beforePhotos = const [],
    this.layoutPhotoUrl,
    this.layoutPhotoNote,
    this.description,
    this.clientNotes,
    this.internalNotes,
  });
}

class DamageLog {
  final String id;
  final String damageType; // 'Pre-existing' | 'Caused during our job'
  final String room;
  final String description;
  final String timestamp;
  final String? photoRef; // local file path or remote URL

  DamageLog({
    required this.id,
    this.damageType = 'Pre-existing',
    required this.room,
    required this.description,
    required this.timestamp,
    this.photoRef,
  });
}

class ProblemReport {
  final String id;
  final String type;
  final String notes;
  final String status; // 'Sent to Dispatch' | 'Seen by Dispatch' | 'Resolved' | 'Queued Offline'
  final String timestamp;
  final String? photoRef;

  ProblemReport({
    required this.id,
    required this.type,
    required this.notes,
    required this.status,
    required this.timestamp,
    this.photoRef,
  });
}

class RunStop {
  final String id;
  final int? stopId;
  final int? jobId;
  final int? runId;
  final int stopOrder;
  final String type; // 'Install' | 'De-install'
  final String address;
  final String suburb;
  final String clientName;
  final String clientPhone;
  final String eta;
  final String accessType; // 'Keysafe' | 'Call Owner' | 'Agent'
  String keysafeCode;
  String accessInstructions;
  String accessInstructionsMasked;
  final String? stylistName;
  final String? stylistPhone;
  final String sizeLabel;

  // Dynamic state
  String status; // 'Not Started' | 'Arrived' | 'Departed'
  StopStep step;
  String? arrivedAt;
  bool gotInYes;
  bool preDamageChecked;
  bool postDamageChecked;
  bool truckParked;
  String? ownerCallStatus;
  final List<RoomItem> items;
  final Map<String, bool> capturedRoomPhotos;
  final Map<String, List<String>> roomCapturedPhotoRefs;
  final Map<String, RoomPhotoRef> roomPhotoRefs;
  final Map<String, bool> cl3Checks;
  final List<DamageLog> damageLogs;
  String? whatSlowedDown;
  String? truckSpaceAfter;
  String? propertySecuredPhotoRef;
  String? propertySecuredPhotoRemoteUrl;
  String? crewSignoffBy;
  // U25: Stylist Sign-Off Before Leave Property
  String? signoffStatus; // 'Waiting' | 'Approved' | 'Fixes Requested' | 'Left without sign-off'
  DateTime? signoffRequestedAt;
  String? signoffNotes;
  // U43: Clean up done before leaving property
  bool cleanupRubbish;
  bool cleanupProtection;
  bool cleanupVacuum;
  bool cleanupVacuumSkipped;
  String? cleanupSkipReason;
  String? cleanupPhotoRef;
  String? cleanupDoneAt;
  // U44: Written arrival no-damage note & leaving Truck Leader sign-off
  String? preDamageNote;
  String? postDamageSignoffBy;
  String? postDamageSignoffAt;

  RunStop({
    required this.id,
    this.stopId,
    this.jobId,
    this.runId,
    required this.stopOrder,
    required this.type,
    required this.address,
    required this.suburb,
    required this.clientName,
    required this.clientPhone,
    required this.eta,
    required this.accessType,
    required this.keysafeCode,
    required this.accessInstructions,
    this.accessInstructionsMasked = '',
    this.stylistName,
    this.stylistPhone,
    this.sizeLabel = 'Medium',
    this.status = 'Not Started',
    this.step = StopStep.drive,
    this.arrivedAt,
    this.gotInYes = false,
    this.preDamageChecked = false,
    this.postDamageChecked = false,
    this.truckParked = false,
    this.ownerCallStatus,
    required this.items,
    required this.capturedRoomPhotos,
    Map<String, List<String>>? roomCapturedPhotoRefs,
    Map<String, RoomPhotoRef>? roomPhotoRefs,
    required this.cl3Checks,
    List<DamageLog>? damageLogs,
    this.whatSlowedDown,
    this.truckSpaceAfter,
    this.propertySecuredPhotoRef,
    this.propertySecuredPhotoRemoteUrl,
    this.cleanupRubbish = false,
    this.cleanupProtection = false,
    this.cleanupVacuum = false,
    this.cleanupVacuumSkipped = false,
    this.cleanupSkipReason,
    this.cleanupPhotoRef,
    this.cleanupDoneAt,
    this.preDamageNote,
    this.postDamageSignoffBy,
    this.postDamageSignoffAt,
    this.crewSignoffBy,
    this.signoffStatus,
    this.signoffRequestedAt,
    this.signoffNotes,
  })  : roomCapturedPhotoRefs = roomCapturedPhotoRefs ?? {},
        roomPhotoRefs = roomPhotoRefs ?? {},
        damageLogs = damageLogs ?? [];

  List<String> get rooms {
    final set = items.map((e) => e.room).where((r) => r.trim().isNotEmpty).toSet();
    if (set.isEmpty) {
      if (capturedRoomPhotos.isNotEmpty) return capturedRoomPhotos.keys.toList();
      return ['General'];
    }
    return set.toList();
  }

  double get placementProgress {
    if (items.isEmpty) return 1.0;
    final done = items.where((i) => i.placed || i.notPlaced).length;
    return done / items.length;
  }

  bool get shouldShowCallOwnerBanner =>
      accessType == 'Call Owner' &&
      status == 'Arrived' &&
      ownerCallStatus != 'Called' &&
      placementProgress >= 0.8;
}

class PendingSyncItem {
  final String label;
  final Future<void> Function() task;

  PendingSyncItem({required this.label, required this.task});
}
