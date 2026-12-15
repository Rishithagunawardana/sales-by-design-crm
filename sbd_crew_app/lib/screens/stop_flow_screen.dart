import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/crew_models.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

class StopFlowScreen extends StatefulWidget {
  const StopFlowScreen({super.key});

  @override
  State<StopFlowScreen> createState() => _StopFlowScreenState();
}

class _StopFlowScreenState extends State<StopFlowScreen> {
  String? _selectedRoom;
  int _cameraRoomIdx = 0;

  @override
  Widget build(BuildContext context) {
    final st = CrewStateScope.of(context);
    final stop = st.currentStopOrNull;

    if (stop == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.route_outlined,
                size: 48, color: SbdColors.mutedLight),
            const SizedBox(height: 12),
            const Text(
              'No job stops assigned yet',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            SbdBigButton(
              label: 'Back to Home',
              onPressed: () => st.go(CrewScreen.home),
            ),
          ],
        ),
      );
    }

    switch (stop.step) {
      case StopStep.drive:
        return _buildDriveStep(context, st, stop);
      case StopStep.arrive:
        return _buildArriveStep(context, st, stop);
      case StopStep.rooms:
        return _buildRoomsStep(context, st, stop);
      case StopStep.camera:
        return _buildCameraStep(context, st, stop);
      case StopStep.leave:
        return _buildLeaveStep(context, st, stop);
    }
  }

  // SCREEN 7: DRIVE & SPEED LOCK (R6)
  Widget _buildDriveStep(BuildContext context, CrewState st, RunStop stop) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locked = st.isMovingSpeedLock && !st.passengerUnlocked;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SbdBadge(
              text: '${stop.type.toUpperCase()} · JOB ${stop.stopOrder} OF ${st.stops.length}',
              bg: stop.type == 'De-install' ? SbdColors.goldSoft : SbdColors.cobaltSoft,
              fg: stop.type == 'De-install' ? SbdColors.goldDark : SbdColors.cobalt,
              icon: stop.type == 'De-install' ? Icons.inventory_2_outlined : Icons.directions_car_outlined,
            ),
            SbdBadge(
              text: 'ETA ${stop.eta}',
              bg: isDark ? SbdColors.surfaceDark : SbdColors.surfaceLight,
              fg: isDark ? Colors.white : SbdColors.obsidian,
              icon: Icons.schedule_rounded,
            ),
          ],
        ),
        if (stop.type == 'De-install') ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SbdColors.goldSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SbdColors.gold),
            ),
            child: const Row(
              children: [
                Icon(Icons.camera_alt_outlined, size: 18, color: SbdColors.goldDark),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'De-install (U24): Take room photos before moving any furniture. Unplanned items default to Reject.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SbdColors.goldDark),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),

        // Map Preview Header + Destination Card
        Card(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: SbdColors.cobalt, width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Minimalist Map Route Strip
              Container(
                height: 112,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                        : [const Color(0xFFEFF6FF), const Color(0xFFDBEAFE)],
                  ),
                ),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: SbdColors.cobalt,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.navigation_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stop.address,
                            style: const TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${stop.type} · ${stop.clientName}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? SbdColors.mutedDark
                                  : SbdColors.mutedLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: () => DeviceServices.openNavigation(
                                context,
                                stop.address,
                              ),
                              icon: const Icon(Icons.near_me_rounded, size: 18),
                              label: const Text('Navigate'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SbdColors.cobalt,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: stop.clientPhone.isEmpty
                                  ? null
                                  : () => DeviceServices.dialPhone(
                                        context,
                                        stop.clientPhone,
                                      ),
                              icon: const Icon(Icons.phone_outlined, size: 18),
                              label: const Text('Call Client'),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (stop.stylistName != null &&
                        stop.stylistName!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: (stop.stylistPhone != null &&
                                  stop.stylistPhone!.isNotEmpty)
                              ? () => DeviceServices.dialPhone(
                                    context,
                                    stop.stylistPhone!,
                                  )
                              : null,
                          icon: const Icon(Icons.support_agent_rounded,
                              size: 16),
                          label: Text(
                            'Call Stylist (${stop.stylistName})',
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? SbdColors.cobaltDark.withOpacity(0.25)
                            : SbdColors.cobaltSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: SbdColors.cobalt,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              stop.accessInstructionsMasked.isNotEmpty
                                  ? stop.accessInstructionsMasked
                                  : 'Entry: ${stop.accessType} (Code revealed on arrival)',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Speed Lock (R6)
                    if (locked)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: SbdColors.goldSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: SbdColors.gold, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.speed_rounded,
                                    color: SbdColors.goldDark),
                                SizedBox(width: 8),
                                Text(
                                  'Vehicle in Motion — Safety Lock',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: SbdColors.goldDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: st.unlockPassenger,
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: SbdColors.obsidian,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('I am a passenger — Unlock'),
                            ),
                          ],
                        ),
                      )
                    else
                      SbdBigButton(
                        label: 'I\'ve Arrived at ${stop.suburb}',
                        icon: Icons.location_on_rounded,
                        onPressed: st.arriveAtStop,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // SCREEN 8: CHECKLIST 2 — ARRIVING (UNLOCKED KEYSAFE)
  Widget _buildArriveStep(BuildContext context, CrewState st, RunStop stop) {
    final canProceed =
        stop.gotInYes && stop.preDamageChecked && stop.truckParked;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CHECKLIST 2 OF 3 · ARRIVING',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: SbdColors.cobalt,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  stop.suburb,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            SbdBadge(
              text: 'On-Site ${stop.arrivedAt ?? "Now"}',
              bg: SbdColors.emeraldSoft,
              fg: SbdColors.emeraldDark,
              icon: Icons.check_circle_outline_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Unlocked High-Contrast Keysafe Access Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [SbdColors.cobaltDark, SbdColors.cobalt],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.lock_open_rounded,
                      color: Colors.white70, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'FULL ACCESS · VISIBLE ON-SITE ONLY',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: stop.keysafeCode));
                  HapticFeedback.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Copied access code: ${stop.keysafeCode}'),
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      stop.keysafeCode,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.copy_rounded,
                        color: Colors.white70, size: 18),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                stop.accessInstructions,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        SbdCheckRow(
          title: 'Arrival GPS & Timestamp Saved',
          subtitle: 'Recorded automatically at ${stop.arrivedAt ?? "now"}',
          checked: true,
          leadingIcon: Icons.my_location_rounded,
        ),
        SbdCheckRow(
          title: 'Did we get into the property?',
          subtitle: stop.gotInYes
              ? 'Entry confirmed'
              : 'Tap to confirm entry — or tap Can\'t Get In below',
          checked: stop.gotInYes,
          leadingIcon: Icons.door_front_door_outlined,
          onTap: () => st.toggleGotIn(!stop.gotInYes),
        ),
        if (!stop.gotInYes) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton.icon(
              onPressed: () => _showCantGetInSheet(context, st),
              icon: const Icon(Icons.lock_person_outlined,
                  size: 18, color: SbdColors.crimson),
              label: const Text(
                'No, Can\'t Get In — Alert Stylist',
                style: TextStyle(
                    color: SbdColors.crimson, fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
                side: BorderSide(color: SbdColors.crimson.withOpacity(0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          if (st.cantGetInActive)
            _buildCantGetInWaitCard(context, st, stop),
        ],
        SbdCheckRow(
          title: 'Arrival damage & cleanliness check (U44)',
          subtitle: stop.damageLogs.isNotEmpty
              ? '${stop.damageLogs.length} issue${stop.damageLogs.length == 1 ? '' : 's'} logged'
              : ((stop.preDamageNote ?? '').isNotEmpty
                  ? '✓ ${stop.preDamageNote}'
                  : 'Tap to write "No damage" inspection note (no one-tap)'),
          checked: stop.preDamageChecked,
          leadingIcon: Icons.fact_check_outlined,
          onTap: () => _showU44ArrivalNoDamageDialog(context, st, stop),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OutlinedButton.icon(
            onPressed: () =>
                _showU44IssueSheet(context, st, stop, stage: 'arrival'),
            icon: const Icon(Icons.add_a_photo_outlined, size: 18),
            label: const Text('Log Damage or Not Clean (2 Photos · U44)'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),

        // Display logged damage photos & notes
        if (stop.damageLogs.isNotEmpty) ...[
          ...stop.damageLogs.map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        if (d.photoRef != null && d.photoRef!.isNotEmpty) ...[
                          GestureDetector(
                            onTap: () => showFullScreenPhotoViewer(
                              context,
                              source: d.photoRef!,
                              title: '${d.damageType} · ${d.room}',
                              subtitle: d.description,
                              headers: st.api.authImageHeaders,
                            ),
                            child: SbdSmartImage(
                              source: d.photoRef,
                              width: 54,
                              height: 54,
                              borderRadius: BorderRadius.circular(10),
                              headers: st.api.authImageHeaders,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${d.room} · ${d.damageType}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                d.description,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        ],

        SbdCheckRow(
          title: 'Truck parked safely & ready to unload',
          subtitle: 'Clear of driveways and neighbours',
          checked: stop.truckParked,
          leadingIcon: Icons.local_parking_rounded,
          onTap: st.toggleTruckParked,
        ),
        const SizedBox(height: 10),
        SbdBigButton(
          label: 'Start Rooms & Placement',
          trailingIcon: Icons.arrow_forward_rounded,
          tone: canProceed ? BigButtonTone.emerald : BigButtonTone.gold,
          onPressed: canProceed ? () => st.setStopStep(StopStep.rooms) : null,
        ),
      ],
    );
  }

  void _showNotPlacedSheet(
    BuildContext context,
    CrewState st,
    RoomItem item,
  ) {
    final reasons = [
      'Did not fit',
      'Client requested removal',
      'Damaged',
      'Wrong room / stylist change',
      'Missing from truck',
    ];
    String selected = item.notPlacedReason ?? reasons.first;
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                20 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mark Not Placed · ${item.name}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: reasons.map((r) {
                      final active = selected == r;
                      return ChoiceChip(
                        label: Text(r),
                        selected: active,
                        selectedColor: SbdColors.crimson,
                        labelStyle: TextStyle(
                          color: active ? Colors.white : null,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setModalState(() => selected = r),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Optional note for stylist...',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SbdBigButton(
                    label: 'Confirm Not Placed',
                    tone: BigButtonTone.crimson,
                    onPressed: () {
                      st.markRoomItemNotPlaced(
                        item,
                        selected,
                        note: noteCtrl.text.trim(),
                      );
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // SCREEN 9: ROOMS & PLACEMENT (with Before Photos, Layout Photos & Furniture Images)
  Widget _buildRoomsStep(BuildContext context, CrewState st, RunStop stop) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rooms = stop.rooms;
    final activeRoom = (_selectedRoom != null && rooms.contains(_selectedRoom))
        ? _selectedRoom!
        : rooms.first;
    final roomItems = stop.items.where((i) => i.room == activeRoom).toList();
    final remaining = stop.items.where((i) => !i.placed && !i.notPlaced).length;
    final photoRef = stop.roomPhotoRefs[activeRoom];
    final refPhotos = <String>[
      if (photoRef?.layoutPhotoUrl != null &&
          photoRef!.layoutPhotoUrl!.isNotEmpty)
        photoRef.layoutPhotoUrl!,
      ...?photoRef?.beforePhotos,
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'ON-SITE EXECUTION',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: SbdColors.emerald,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Rooms & Placement · ${stop.suburb}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),

        // Horizontal Room Tabs
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: rooms.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final r = rooms[i];
              final active = r == activeRoom;
              final itemsInR = stop.items.where((it) => it.room == r).toList();
              final allDone = itemsInR.isNotEmpty &&
                  itemsInR.every((it) => it.placed || it.notPlaced);
              return ChoiceChip(
                label: Text(allDone ? '$r ✓' : r),
                selected: active,
                onSelected: (_) => setState(() => _selectedRoom = r),
                selectedColor: SbdColors.obsidian,
                labelStyle: TextStyle(
                  color: active ? Colors.white : null,
                  fontWeight: FontWeight.w700,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),

        // Stylist Reference Photos (Before / Layout) for this room
        if (refPhotos.isNotEmpty ||
            (photoRef?.description?.isNotEmpty ?? false)) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.photo_library_outlined,
                          size: 16, color: SbdColors.cobalt),
                      SizedBox(width: 6),
                      Text(
                        'ROOM REFERENCE & STYLING NOTES',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: SbdColors.cobalt,
                        ),
                      ),
                    ],
                  ),
                  if (photoRef?.description?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 6),
                    Text(
                      photoRef!.description!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color:
                            isDark ? SbdColors.mutedDark : SbdColors.mutedLight,
                      ),
                    ),
                  ],
                  if (refPhotos.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: refPhotos.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final url = refPhotos[idx];
                          return GestureDetector(
                            onTap: () => showFullScreenPhotoViewer(
                              context,
                              source: url,
                              title: '$activeRoom · Reference Photo',
                              subtitle: photoRef?.description,
                              headers: st.api.authImageHeaders,
                            ),
                            child: Stack(
                              children: [
                                SbdSmartImage(
                                  source: url,
                                  width: 126,
                                  height: 92,
                                  borderRadius: BorderRadius.circular(12),
                                  headers: st.api.authImageHeaders,
                                ),
                                Positioned(
                                  right: 6,
                                  bottom: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.6),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.zoom_in_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Room Placement Item Cards (with photos + Not Placed action)
        ...roomItems.map((item) {
          final bg = item.placed
              ? (isDark
                  ? SbdColors.emeraldDark.withOpacity(0.32)
                  : SbdColors.emeraldSoft)
              : (item.notPlaced
                  ? SbdColors.crimsonSoft
                  : (isDark ? SbdColors.surfaceDark : SbdColors.surfaceLight));
          final border = item.placed
              ? SbdColors.emerald
              : (item.notPlaced
                  ? SbdColors.crimson
                  : (isDark ? SbdColors.borderDark : SbdColors.borderLight));

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => st.toggleRoomItem(item),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: border,
                      width: (item.placed || item.notPlaced) ? 1.8 : 1.1,
                    ),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: (item.imageUrl != null &&
                                item.imageUrl!.isNotEmpty)
                            ? () => showFullScreenPhotoViewer(
                                  context,
                                  source: item.imageUrl!,
                                  title: item.name,
                                  subtitle: item.notes,
                                  headers: st.api.authImageHeaders,
                                )
                            : null,
                        child: SbdSmartImage(
                          source: item.imageUrl,
                          width: 56,
                          height: 56,
                          borderRadius: BorderRadius.circular(12),
                          headers: st.api.authImageHeaders,
                          fallbackIcon: Icons.chair_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.notPlaced
                                  ? 'Not placed: ${item.notPlacedReason ?? "Returned to truck"}'
                                  : item.notes,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: item.notPlaced
                                    ? SbdColors.crimsonDark
                                    : (isDark
                                        ? SbdColors.mutedDark
                                        : SbdColors.mutedLight),
                              ),
                            ),
                            if (item.crewNote != null &&
                                item.crewNote!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: item.crewNoteAcked
                                      ? SbdColors.emeraldSoft
                                      : SbdColors.goldSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Stylist Note: ${item.crewNote}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: item.crewNoteAcked
                                              ? SbdColors.emeraldDark
                                              : SbdColors.goldDark,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: item.crewNoteAcked
                                          ? null
                                          : () => st.ackCrewNote(item),
                                      child: Text(
                                        item.crewNoteAcked ? '✓ Noted' : 'Got it',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: item.crewNoteAcked
                                              ? SbdColors.emerald
                                              : SbdColors.cobalt,
                                          decoration: item.crewNoteAcked
                                              ? null
                                              : TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: item.placed
                                  ? SbdColors.emerald
                                  : (item.notPlaced
                                      ? SbdColors.crimson
                                      : Colors.transparent),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: item.placed
                                    ? SbdColors.emerald
                                    : (item.notPlaced
                                        ? SbdColors.crimson
                                        : const Color(0xFF94A3B8)),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              item.placed
                                  ? Icons.check_rounded
                                  : (item.notPlaced
                                      ? Icons.close_rounded
                                      : Icons.circle_outlined),
                              size: 18,
                              color: (item.placed || item.notPlaced)
                                  ? Colors.white
                                  : Colors.transparent,
                            ),
                          ),
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: () =>
                                _showNotPlacedSheet(context, st, item),
                            child: const Text(
                              'Skip?',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: SbdColors.mutedLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 12),

        SbdBigButton(
          label: remaining > 0
              ? 'Continue to Photos ($remaining items left)'
              : 'Take Completion Photos',
          icon: Icons.camera_alt_rounded,
          tone: remaining > 0 ? BigButtonTone.cobalt : BigButtonTone.emerald,
          onPressed: () {
            _cameraRoomIdx = 0;
            st.setStopStep(StopStep.camera);
          },
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _showTruckSwapOrExtraSheet(context, st, stop),
          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
          label: const Text('Swap or Add Extra from Truck (U29)'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ],
    );
  }

  // U29: Interactive Swap / Add Extra from Truck Contents Bottom Sheet
  void _showTruckSwapOrExtraSheet(
    BuildContext context,
    CrewState st,
    RunStop stop,
  ) {
    String mode = stop.items.isNotEmpty ? 'swap' : 'extra';
    RoomItem? selectedOld = stop.items.isNotEmpty ? stop.items.first : null;
    String selectedRoom =
        stop.rooms.isNotEmpty ? stop.rooms.first : 'Living Room';
    final truckItems = st.activeTruckContents;
    TruckContentItem? selectedTruckItem =
        truckItems.isNotEmpty ? truckItems.first : null;
    final customNameCtrl = TextEditingController(
      text: selectedTruckItem?.name ?? '',
    );
    const swapReasons = [
      "Doesn't fit the space",
      'Damaged / marked',
      'Stylist requested change',
      'Client preference',
    ];
    const extraReasons = [
      'Missed on the quote',
      'Stylist requested extra',
      'Client requested extra',
    ];
    String selectedReason =
        mode == 'swap' ? swapReasons.first : extraReasons.first;
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final reasons = mode == 'swap' ? swapReasons : extraReasons;
            if (!reasons.contains(selectedReason)) {
              selectedReason = reasons.first;
            }
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                20 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Swap or Add Extra from Truck',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Swap Planned Item')),
                          selected: mode == 'swap',
                          onSelected: stop.items.isEmpty
                              ? null
                              : (_) => setModalState(() {
                                    mode = 'swap';
                                    selectedReason = swapReasons.first;
                                  }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Add Extra Item')),
                          selected: mode == 'extra',
                          onSelected: (_) => setModalState(() {
                            mode = 'extra';
                            selectedReason = extraReasons.first;
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (mode == 'swap' && stop.items.isNotEmpty) ...[
                    const Text(
                      'Planned item being replaced',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<RoomItem>(
                      value: selectedOld,
                      isExpanded: true,
                      items: stop.items
                          .map((it) => DropdownMenuItem(
                                value: it,
                                child: Text('${it.room} · ${it.name}',
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setModalState(() => selectedOld = v),
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    const Text(
                      'Room',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedRoom,
                      isExpanded: true,
                      items: (stop.rooms.isNotEmpty
                              ? stop.rooms
                              : ['Living Room', 'Master Bedroom', 'Dining'])
                          .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedRoom = v);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (truckItems.isNotEmpty) ...[
                    const Text(
                      'Pick piece currently on truck (optional)',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<TruckContentItem?>(
                      value: selectedTruckItem,
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem<TruckContentItem?>(
                          value: null,
                          child: Text('Other / type item name below'),
                        ),
                        ...truckItems.map((tc) => DropdownMenuItem(
                              value: tc,
                              child: Text(
                                '${tc.name} (×${tc.qty})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            )),
                      ],
                      onChanged: (v) => setModalState(() {
                        selectedTruckItem = v;
                        if (v != null) customNameCtrl.text = v.name;
                      }),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: customNameCtrl,
                    decoration: InputDecoration(
                      labelText: mode == 'swap'
                          ? 'Replacement item name'
                          : 'Extra item name',
                      hintText: 'e.g. Oak Occasional Chair',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Reason',
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: reasons
                        .map((r) => ChoiceChip(
                              label: Text(r),
                              selected: selectedReason == r,
                              onSelected: (_) =>
                                  setModalState(() => selectedReason = r),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  SbdBigButton(
                    label: submitting
                        ? 'Syncing...'
                        : (mode == 'swap'
                            ? 'Confirm Swap & Notify Stylist'
                            : 'Add Extra & Notify Stylist'),
                    tone: BigButtonTone.emerald,
                    onPressed: submitting
                        ? null
                        : () async {
                            final itemName = customNameCtrl.text.trim();
                            if (itemName.isEmpty) return;
                            setModalState(() => submitting = true);
                            if (mode == 'swap' && selectedOld != null) {
                              await st.swapTruckItem(
                                oldItem: selectedOld!,
                                newItemName: itemName,
                                truckContentId: selectedTruckItem?.contentId,
                                reason: selectedReason,
                              );
                            } else {
                              await st.addExtraTruckItem(
                                itemName: itemName,
                                roomName: selectedRoom,
                                truckContentId: selectedTruckItem?.contentId,
                                reason: selectedReason,
                              );
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // SCREEN 10: GUIDED COMPLETION CAMERA (Real Camera + Gallery + Preview + Upload)
  Widget _buildCameraStep(BuildContext context, CrewState st, RunStop stop) {
    final rooms = stop.capturedRoomPhotos.isNotEmpty
        ? stop.capturedRoomPhotos.keys.toList()
        : stop.rooms;
    final idx = _cameraRoomIdx.clamp(0, rooms.length - 1);
    final currentRoom = rooms[idx];
    final photos = stop.roomCapturedPhotoRefs[currentRoom] ?? const <String>[];
    final captured = (stop.capturedRoomPhotos[currentRoom] ?? false) ||
        photos.isNotEmpty;
    final allCaptured =
        rooms.every((r) => (stop.capturedRoomPhotos[r] ?? false));

    Future<void> takePhoto({ImageSource? directSource}) async {
      final picked = await DeviceServices.captureOrPickPhoto(
        context,
        title: '$currentRoom Completion Photo',
        directSource: directSource,
      );
      if (picked != null) {
        await st.captureRoomPhoto(currentRoom, picked);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$currentRoom photo saved & synced.'),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Guided Viewfinder with Real Captured Photo Preview
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: SbdColors.obsidian,
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (photos.isNotEmpty)
                    GestureDetector(
                      onTap: () => showFullScreenPhotoViewer(
                        context,
                        source: photos.last,
                        title: '$currentRoom · Completed Photo',
                        subtitle:
                            '${photos.length} photo${photos.length == 1 ? '' : 's'} captured',
                        headers: st.api.authImageHeaders,
                      ),
                      child: SbdSmartImage(
                        source: photos.last,
                        fit: BoxFit.cover,
                        headers: st.api.authImageHeaders,
                      ),
                    ),
                  if (photos.isNotEmpty)
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.55),
                            Colors.transparent,
                            Colors.black.withOpacity(0.75),
                          ],
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SbdBadge(
                              text:
                                  '$currentRoom · ${idx + 1} of ${rooms.length}',
                              bg: Colors.black.withOpacity(0.55),
                              fg: Colors.white,
                              icon: Icons.camera_alt_outlined,
                            ),
                            if (photos.isNotEmpty)
                              SbdBadge(
                                text:
                                    '${photos.length} saved',
                                bg: SbdColors.emerald,
                                fg: Colors.white,
                                icon: Icons.check_rounded,
                              )
                            else
                              IconButton(
                                tooltip: 'Pick from Gallery',
                                onPressed: () =>
                                    takePhoto(directSource: ImageSource.gallery),
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  color: Colors.white70,
                                ),
                              ),
                          ],
                        ),
                        if (photos.isEmpty)
                          Column(
                            children: [
                              const Icon(
                                Icons.crop_free_rounded,
                                size: 64,
                                color: Colors.white38,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Frame $currentRoom & Tap Shutter',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Opens real camera or gallery picker',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.6),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          )
                        else
                          const SizedBox.shrink(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: idx > 0
                                  ? () => setState(() => _cameraRoomIdx--)
                                  : null,
                              icon: const Icon(
                                Icons.chevron_left_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: () => takePhoto(),
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 4),
                                      color: captured
                                          ? SbdColors.emerald
                                          : Colors.white.withOpacity(0.92),
                                    ),
                                    child: Icon(
                                      captured
                                          ? Icons.add_a_photo_rounded
                                          : Icons.camera_rounded,
                                      color: captured
                                          ? Colors.white
                                          : SbdColors.obsidian,
                                      size: 30,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            IconButton(
                              onPressed: idx < rooms.length - 1
                                  ? () => setState(() => _cameraRoomIdx++)
                                  : null,
                              icon: const Icon(
                                Icons.chevron_right_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (photos.isNotEmpty) ...[
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, pIdx) {
                  final ref = photos[pIdx];
                  return Stack(
                    children: [
                      GestureDetector(
                        onTap: () => showFullScreenPhotoViewer(
                          context,
                          source: ref,
                          title: '$currentRoom · Photo ${pIdx + 1}',
                          headers: st.api.authImageHeaders,
                        ),
                        child: SbdSmartImage(
                          source: ref,
                          width: 64,
                          height: 64,
                          borderRadius: BorderRadius.circular(10),
                          headers: st.api.authImageHeaders,
                        ),
                      ),
                      Positioned(
                        right: 2,
                        top: 2,
                        child: GestureDetector(
                          onTap: () =>
                              st.removeRoomCapturedPhoto(currentRoom, ref),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.black87,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
          ],
          SbdBigButton(
            label: allCaptured
                ? 'Next: Checklist 3 (Leave)'
                : 'Continue to Checklist 3',
            trailingIcon: Icons.arrow_forward_rounded,
            tone: allCaptured ? BigButtonTone.emerald : BigButtonTone.cobalt,
            onPressed: () => st.setStopStep(StopStep.leave),
          ),
        ],
      ),
    );
  }

  void _showCantGetInSheet(BuildContext context, CrewState st) {
    const reasons = [
      'Keysafe code wrong',
      'No keys in lockbox',
      'Someone home',
      'Agent not here',
      'Other',
    ];
    String selected = reasons.first;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Can\'t Get In',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Select why entry is blocked — Stylist & Dispatch will be alerted and a wait timer will start.',
                  style: TextStyle(fontSize: 13, color: SbdColors.mutedLight),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: reasons.map((r) {
                    final active = selected == r;
                    return ChoiceChip(
                      label: Text(r),
                      selected: active,
                      selectedColor: SbdColors.crimson,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : null,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                      onSelected: (_) => setModalState(() => selected = r),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                SbdBigButton(
                  label: 'Alert Stylist & Start Wait Timer',
                  icon: Icons.timer_outlined,
                  tone: BigButtonTone.crimson,
                  onPressed: () {
                    Navigator.pop(ctx);
                    st.triggerCantGetIn(selected);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Stylist notified — wait timer started'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCantGetInWaitCard(
    BuildContext context,
    CrewState st,
    RunStop stop,
  ) {
    final callPhone = (stop.stylistPhone != null && stop.stylistPhone!.isNotEmpty)
        ? stop.stylistPhone!
        : st.officePhone;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SbdColors.goldSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SbdColors.gold, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Waiting — ${st.cantGetInReason}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: SbdColors.goldDark,
                  ),
                ),
              ),
              StreamBuilder<int>(
                stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
                builder: (context, _) {
                  final elapsed = st.cantGetInStartedAt != null
                      ? DateTime.now().difference(st.cantGetInStartedAt!)
                      : Duration.zero;
                  final mm = elapsed.inMinutes.toString().padLeft(2, '0');
                  final ss = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
                  return Text(
                    '$mm:$ss',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: SbdColors.goldDark,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => DeviceServices.dialPhone(context, callPhone),
                icon: const Icon(Icons.phone_outlined, size: 16),
                label: const Text('Call Stylist'),
              ),
              ElevatedButton.icon(
                onPressed: () => st.resolveCantGetIn('Got in'),
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text('Got In'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SbdColors.emerald,
                  foregroundColor: Colors.white,
                ),
              ),
              OutlinedButton(
                onPressed: () => st.resolveCantGetIn('Skip and come back'),
                child: const Text('Skip & Come Back'),
              ),
              ElevatedButton(
                onPressed: () => st.resolveCantGetIn('Reschedule'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SbdColors.crimson,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Reschedule'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _capturePropertySecuredPhoto(
    BuildContext context,
    CrewState st,
  ) async {
    final photo = await DeviceServices.captureOrPickPhoto(
      context,
      title: 'Locked Keysafe / Front Door Photo',
    );
    if (photo != null) {
      await st.savePropertySecuredPhoto(photo);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Property secured photo saved.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // SCREEN 11: CHECKLIST 3 — LEAVING PROPERTY (C3.D, R4, E10, E20)
  Widget _buildLeaveStep(BuildContext context, CrewState st, RunStop stop) {
    final cl3ChecksDone = stop.cl3Checks.values.every((v) => v);
    final postLogs = stop.damageLogs
        .where((d) => d.damageType == 'Caused during our job')
        .toList();
    final postDmgDone = stop.postDamageChecked || postLogs.isNotEmpty;
    final cleanupDone = (stop.cleanupDoneAt ?? '').isNotEmpty;
    final truckSpaceDone = (stop.truckSpaceAfter ?? '').isNotEmpty;
    final signOffDone = (stop.crewSignoffBy ?? '').isNotEmpty;
    final securedPhotoDone = (stop.propertySecuredPhotoRef ?? '').isNotEmpty;
    final allDone = cl3ChecksDone && cleanupDone && postDmgDone && truckSpaceDone && signOffDone;

    const delayOptions = [
      'Nothing — smooth run',
      'Stairs / lift access',
      'Parking distance',
      'Waiting for keys / access',
      'Tight doorways',
    ];
    const spaceOptions = ['Plenty', 'Tight', 'Full'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'CHECKLIST 3 OF 3 · DEPARTURE',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: SbdColors.emerald,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Leave ${stop.suburb}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        // U25: Live Stylist Sign-Off before Leave Property
        _buildStylistSignoffCard(context, st, stop),
        // U43: Clean up done before leaving property (after Stylist sign-off, before Keys)
        SbdCheckRow(
          title: 'Clean up done (U43 — Required)',
          subtitle: cleanupDone
              ? (stop.cleanupVacuumSkipped
                  ? '✓ Done (Vacuum skipped — Admin notified)'
                  : '✓ Rubbish out, protection lifted, vacuumed & photo saved')
              : 'Tap to complete rubbish, protection, vacuum & entry photo',
          checked: cleanupDone,
          leadingIcon: Icons.cleaning_services_rounded,
          onTap: () => _showU43CleanupSheet(context, st, stop),
        ),
        SbdCheckRow(
          title: 'All keys returned to keysafe / agent',
          subtitle: 'Confirm lockbox scrambled and closed',
          checked: stop.cl3Checks['keys_returned'] ?? false,
          leadingIcon: Icons.key_rounded,
          onTap: () => st.toggleCl3('keys_returned'),
        ),
        SbdCheckRow(
          title: 'Lights, AC & appliances turned off',
          subtitle: 'Final walkthrough complete',
          checked: stop.cl3Checks['lights_off'] ?? false,
          leadingIcon: Icons.lightbulb_outline_rounded,
          onTap: () => st.toggleCl3('lights_off'),
        ),
        SbdCheckRow(
          title: 'Property secured photo (locked keysafe / door)',
          subtitle: securedPhotoDone
              ? 'Secured photo saved — tap to retake'
              : 'Tap to snap photo of locked keysafe or front door (R4)',
          checked: (stop.cl3Checks['doors_locked'] ?? false) || securedPhotoDone,
          leadingIcon: Icons.lock_outline_rounded,
          trailingIcon: Icons.camera_alt_rounded,
          onTap: () => _capturePropertySecuredPhoto(context, st),
        ),
        if (securedPhotoDone)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => showFullScreenPhotoViewer(
                context,
                source: stop.propertySecuredPhotoRef!,
                title: 'Property Secured Photo',
                subtitle: stop.address,
                headers: st.api.authImageHeaders,
              ),
              child: SbdSmartImage(
                source: stop.propertySecuredPhotoRef,
                width: double.infinity,
                height: 140,
                borderRadius: BorderRadius.circular(14),
                headers: st.api.authImageHeaders,
              ),
            ),
          ),
        SbdCheckRow(
          title: 'Property clear & tidy',
          subtitle: 'No rubbish, blankets, or tools left behind',
          checked: stop.cl3Checks['site_tidy'] ?? false,
          leadingIcon: Icons.cleaning_services_outlined,
          onTap: () => st.toggleCl3('site_tidy'),
        ),

        // U44: Damage check on leaving (Truck Leader sign-off OR log new damage)
        SbdCheckRow(
          title: 'Damage check on leaving (U44 — Required)',
          subtitle: postLogs.isNotEmpty
              ? '${postLogs.length} new damage item${postLogs.length == 1 ? '' : 's'} logged'
              : (stop.postDamageChecked
                  ? '✓ Truck Leader (${stop.postDamageSignoffBy ?? 'Signed'}): No new damage'
                  : 'Tap for Truck Leader sign-off: caused no new damage'),
          checked: postDmgDone,
          leadingIcon: Icons.verified_user_outlined,
          onTap: () => st.saveU44NoDamageLeaving(),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: OutlinedButton.icon(
            onPressed: () =>
                _showU44IssueSheet(context, st, stop, stage: 'leaving'),
            icon: const Icon(Icons.report_problem_outlined,
                size: 18, color: SbdColors.crimson),
            label: Text(
              postLogs.isNotEmpty
                  ? 'Log New Damage (2 Photos · ${postLogs.length} logged)'
                  : 'Log New Damage Caused During Job (2 Photos · U44)',
              style: const TextStyle(
                  color: SbdColors.crimson, fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 46),
              side: BorderSide(color: SbdColors.crimson.withOpacity(0.4)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),

        // E10: Truck Space Now (Required)
        const Text(
          'Truck space now (Required)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Row(
          children: spaceOptions.map((opt) {
            final active = stop.truckSpaceAfter == opt;
            final col = opt == 'Full'
                ? SbdColors.crimson
                : (opt == 'Tight' ? SbdColors.gold : SbdColors.emerald);
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: opt == 'Full' ? 0 : 8),
                child: ChoiceChip(
                  label: Center(child: Text(opt)),
                  selected: active,
                  selectedColor: col,
                  labelStyle: TextStyle(
                    color: active ? Colors.white : null,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                  onSelected: (_) =>
                      st.setStopDepartureMeta(truckSpaceAfter: opt),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        // C3.D: Crew Sign-Off (Required)
        SbdCheckRow(
          title: 'Crew sign-off (Required)',
          subtitle: signOffDone
              ? 'Signed off by ${stop.crewSignoffBy}'
              : 'Tap once to sign off for ${st.crewNames.isNotEmpty ? st.crewNames : st.firstName}',
          checked: signOffDone,
          leadingIcon: Icons.draw_outlined,
          onTap: st.signOffStop,
        ),

        const Text(
          'What slowed us down? (Optional)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: delayOptions.map((opt) {
            final active = stop.whatSlowedDown == opt;
            return ChoiceChip(
              label: Text(opt),
              selected: active,
              selectedColor: SbdColors.obsidian,
              labelStyle: TextStyle(
                color: active ? Colors.white : null,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              onSelected: (_) => st.setStopDepartureMeta(whatSlowedDown: opt),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        SbdBigButton(
          label: 'Complete & Depart Property',
          trailingIcon: Icons.arrow_forward_rounded,
          tone: allDone ? BigButtonTone.emerald : BigButtonTone.gold,
          onPressed: allDone ? st.departStop : null,
        ),
      ],
    );
  }

  // U25: Live Stylist Sign-Off Card (request OK, track wait, or log left without sign-off)
  Widget _buildStylistSignoffCard(
    BuildContext context,
    CrewState st,
    RunStop stop,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = (stop.signoffStatus ?? '').trim();
    final isApproved = status == 'Approved';
    final isWaiting = status == 'Waiting';
    final isLeftWithout = status == 'Left without sign-off';
    final isFixes = status == 'Fixes Requested';

    final Color accent = isApproved
        ? SbdColors.emerald
        : (isFixes
            ? SbdColors.crimson
            : (isWaiting ? SbdColors.gold : SbdColors.cobalt));

    String subtitle;
    if (isApproved) {
      subtitle = 'Stylist approved finished room photos';
    } else if (isFixes) {
      subtitle = (stop.signoffNotes ?? '').isNotEmpty
          ? 'Fixes requested: ${stop.signoffNotes}'
          : 'Stylist requested fixes before leaving';
    } else if (isLeftWithout) {
      subtitle = 'Logged: Left without sign-off';
    } else if (isWaiting) {
      final mins = stop.signoffRequestedAt != null
          ? DateTime.now().difference(stop.signoffRequestedAt!).inMinutes
          : 0;
      subtitle = 'Waiting for Stylist OK (${mins}m elapsed · 15m timeout)';
    } else {
      subtitle = 'Send finished room photos to Stylist for OK';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: accent.withOpacity(0.45), width: 1.4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isApproved
                        ? Icons.verified_rounded
                        : Icons.verified_user_outlined,
                    size: 20,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Stylist Sign-Off (U25)',
                      style:
                          TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (status.isNotEmpty)
                    SbdBadge(
                      text: status,
                      bg: accent.withOpacity(0.15),
                      fg: accent,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? SbdColors.mutedDark : SbdColors.mutedLight,
                ),
              ),
              const SizedBox(height: 10),
              if (status.isEmpty || isFixes)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: st.requestStylistSignoff,
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: Text(isFixes
                        ? 'Re-send Photos for Stylist OK'
                        : 'Send Photos for Stylist OK'),
                    style: FilledButton.styleFrom(
                      backgroundColor: SbdColors.cobalt,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                )
              else if (isWaiting)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => st.respondStylistSignoff('Approved'),
                        style: FilledButton.styleFrom(
                          backgroundColor: SbdColors.emerald,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Stylist OK'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            st.respondStylistSignoff('Left without sign-off'),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Leave Anyway'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  // U44: Written "No damage" arrival inspection note (replaces one-tap)
  Future<void> _showU44ArrivalNoDamageDialog(
    BuildContext context,
    CrewState st,
    RunStop stop,
  ) async {
    const prefix = 'Inspected the property and found no damage: ';
    final ctrl = TextEditingController(
      text: (stop.preDamageNote ?? '').isNotEmpty ? stop.preDamageNote : prefix,
    );
    String? err;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Arrival Inspection Note (U44)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add where you checked (e.g. all rooms, hallway, entry). One-tap confirmation is disabled.',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                maxLines: 3,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  errorText: err,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final text = ctrl.text.trim();
                final after = text.toLowerCase().startsWith(prefix.trim().toLowerCase())
                    ? text.substring(prefix.trim().length).trim()
                    : text;
                if (after.length < 8 || after.split(RegExp(r'\s+')).length < 2) {
                  setDlg(() => err = 'Write at least a few words about where you checked.');
                  return;
                }
                Navigator.pop(ctx);
                await st.saveU44NoDamageArrival(text);
              },
              child: const Text('Save Note'),
            ),
          ],
        ),
      ),
    );
  }

  // U43: Clean up done before leaving property (rubbish, protection, vacuum/skip, entry photo)
  Future<void> _showU43CleanupSheet(
    BuildContext context,
    CrewState st,
    RunStop stop,
  ) async {
    bool rubbish = stop.cleanupRubbish;
    bool protection = stop.cleanupProtection;
    bool vacuum = stop.cleanupVacuum;
    bool skipVac = stop.cleanupVacuumSkipped;
    String photoRef = stop.cleanupPhotoRef ?? '';
    final reasonCtrl = TextEditingController(text: stop.cleanupSkipReason ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Clean up done (U43)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  value: rubbish,
                  onChanged: (v) => setSheet(() => rubbish = v ?? false),
                  title: const Text('Rubbish and packaging taken away'),
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  value: protection,
                  onChanged: (v) => setSheet(() => protection = v ?? false),
                  title: const Text('Floor and wall protection lifted'),
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  value: vacuum,
                  onChanged: (v) => setSheet(() {
                    vacuum = v ?? false;
                    if (vacuum) skipVac = false;
                  }),
                  title: const Text('Quick vacuum at the end'),
                  contentPadding: EdgeInsets.zero,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setSheet(() {
                      skipVac = !skipVac;
                      if (skipVac) vacuum = false;
                    }),
                    child: Text(skipVac ? '⚠️ Vacuum skipped (tap to undo)' : 'Skip vacuum (Truck Leader)'),
                  ),
                ),
                if (skipVac)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: reasonCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Reason for skipping vacuum (sent to Admin)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await DeviceServices.captureOrPickPhoto(
                      ctx,
                      title: 'Entry / Main Room Photo',
                    );
                    if (picked != null) {
                      setSheet(() => photoRef = picked.localPath);
                    }
                  },
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: Text(
                    photoRef.isNotEmpty
                        ? '✓ Entry / Main Room Photo Saved (Retake)'
                        : 'Take Photo of Entry or Main Room (Required)',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
                if (photoRef.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SbdSmartImage(
                    source: photoRef,
                    width: double.infinity,
                    height: 120,
                    borderRadius: BorderRadius.circular(12),
                    headers: st.api.authImageHeaders,
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (!rubbish || !protection) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Tick rubbish & protection first.')),
                      );
                      return;
                    }
                    if (!vacuum && !skipVac) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Tick quick vacuum or tap Skip vacuum with a reason.')),
                      );
                      return;
                    }
                    if (skipVac && reasonCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Enter a reason for skipping the vacuum.')),
                      );
                      return;
                    }
                    if (photoRef.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Take a photo of the entry or main room first.')),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    await st.saveU43Cleanup(
                      rubbish: rubbish,
                      protection: protection,
                      vacuum: vacuum,
                      vacuumSkipped: skipVac,
                      skipReason: reasonCtrl.text.trim(),
                      photoRef: photoRef,
                    );
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: const Text('Clean up done', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // U44: 2-photo Damage / Not Clean logger (Close-up + Zoomed-out required)
  Future<void> _showU44IssueSheet(
    BuildContext context,
    CrewState st,
    RunStop stop, {
    required String stage, // 'arrival' | 'leaving'
  }) async {
    String issueKind = 'damage';
    final roomCtrl = TextEditingController(
      text: stop.rooms.isNotEmpty ? stop.rooms.first : 'Hallway / Entry',
    );
    final noteCtrl = TextEditingController();
    PickedPhoto? closeupPhoto;
    PickedPhoto? widePhoto;
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stage == 'leaving'
                      ? 'Log New Damage on Leaving (U44)'
                      : 'Log Arrival Damage / Not Clean (U44)',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Both a close-up photo and a zoomed-out photo are required.',
                  style: TextStyle(fontSize: 12.5, color: SbdColors.mutedLight),
                ),
                const SizedBox(height: 12),
                if (stage == 'arrival') ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Pre-existing Damage'),
                        selected: issueKind == 'damage',
                        selectedColor: SbdColors.gold,
                        labelStyle: TextStyle(
                          color: issueKind == 'damage' ? Colors.white : null,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setSheet(() => issueKind = 'damage'),
                      ),
                      ChoiceChip(
                        label: const Text('Not Clean'),
                        selected: issueKind == 'not_clean',
                        selectedColor: SbdColors.cobalt,
                        labelStyle: TextStyle(
                          color:
                              issueKind == 'not_clean' ? Colors.white : null,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setSheet(() => issueKind = 'not_clean'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Room / Area *',
                    hintText: 'e.g. Hallway wall near front door',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Short description *',
                    hintText: 'Describe the mark, scuff, dent, or mess...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SbdCheckRow(
                  title: '1. Close-up Photo (Required)',
                  subtitle: closeupPhoto != null
                      ? 'Close-up captured — tap to retake'
                      : 'Tap to take close-up photo',
                  checked: closeupPhoto != null,
                  leadingIcon: Icons.zoom_in_rounded,
                  trailingIcon: Icons.camera_alt_rounded,
                  onTap: () async {
                    final p = await DeviceServices.captureOrPickPhoto(
                      ctx,
                      title: '1. Close-up Photo',
                    );
                    if (p != null) setSheet(() => closeupPhoto = p);
                  },
                ),
                if (closeupPhoto != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SbdSmartImage(
                      source: closeupPhoto!.localPath,
                      width: double.infinity,
                      height: 100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                SbdCheckRow(
                  title: '2. Zoomed-out Context Photo (Required)',
                  subtitle: widePhoto != null
                      ? 'Zoomed-out photo captured — tap to retake'
                      : 'Tap to take wide room-context photo',
                  checked: widePhoto != null,
                  leadingIcon: Icons.crop_free_rounded,
                  trailingIcon: Icons.camera_alt_rounded,
                  onTap: () async {
                    final p = await DeviceServices.captureOrPickPhoto(
                      ctx,
                      title: '2. Zoomed-out Context Photo',
                    );
                    if (p != null) setSheet(() => widePhoto = p);
                  },
                ),
                if (widePhoto != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SbdSmartImage(
                      source: widePhoto!.localPath,
                      width: double.infinity,
                      height: 100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                const SizedBox(height: 6),
                SbdBigButton(
                  label: submitting
                      ? 'Uploading 2 Photos...'
                      : (stage == 'leaving'
                          ? 'Submit New Damage (Notify Admin)'
                          : 'Save Arrival Issue'),
                  tone: stage == 'leaving'
                      ? BigButtonTone.crimson
                      : BigButtonTone.gold,
                  onPressed: submitting
                      ? null
                      : () async {
                          final note = noteCtrl.text.trim();
                          final room = roomCtrl.text.trim().isEmpty
                              ? 'General'
                              : roomCtrl.text.trim();
                          if (note.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Enter a short description first.'),
                              ),
                            );
                            return;
                          }
                          if (closeupPhoto == null || widePhoto == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Both a close-up photo and a zoomed-out photo are required.'),
                              ),
                            );
                            return;
                          }
                          setSheet(() => submitting = true);
                          Navigator.pop(ctx);
                          await st.logU44Issue(
                            stage: stage,
                            issueKind:
                                stage == 'leaving' ? 'damage' : issueKind,
                            room: room,
                            note: note,
                            closeupPhoto: closeupPhoto!,
                            widePhoto: widePhoto!,
                          );
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
