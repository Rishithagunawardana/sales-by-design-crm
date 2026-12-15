import 'package:flutter/material.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

class EndOfDayScreen extends StatefulWidget {
  const EndOfDayScreen({super.key});

  @override
  State<EndOfDayScreen> createState() => _EndOfDayScreenState();
}

class _EndOfDayScreenState extends State<EndOfDayScreen> {
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _captureReturnPhoto(BuildContext context, CrewState st) async {
    final photo = await DeviceServices.captureOrPickPhoto(
      context,
      title: 'Truck Return Photo',
    );
    if (photo != null) {
      await st.saveTruckReturnPhoto(photo, notes: _notesCtrl.text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Truck return photo captured & uploaded.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = CrewStateScope.of(context);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const Text(
          'END OF DAY',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: SbdColors.gold,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Truck Return & Clock Out',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 16),

        // Executive Obsidian Shift Summary Hero Card
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF141821), Color(0xFF1E2533)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: SbdColors.gold.withOpacity(0.28),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.42 : 0.16),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              SbdProgressRing(
                progress: st.progressPct,
                size: 78,
                color: st.progressPct >= 1.0
                    ? SbdColors.emeraldBright
                    : SbdColors.goldBright,
                trackColor: Colors.white.withOpacity(0.14),
                textColor: Colors.white,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SHIFT SUMMARY',
                      style: TextStyle(
                        color: SbdColors.goldBright,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${st.completedJobsCount} of ${st.stops.length} Jobs Complete',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${st.doneTasks} Tasks Logged · Started ${st.shiftStart ?? '--'}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.72),
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        const Text(
          'Truck Return Status',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            'Empty Return',
            'Remaining Stock',
            'Unloaded at Warehouse',
          ].map((status) {
            final active = st.truckReturnStatus == status;
            return ChoiceChip(
              label: Text(status),
              selected: active,
              selectedColor: SbdColors.cobalt,
              labelStyle: TextStyle(
                color: active ? Colors.white : null,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
              onSelected: (_) => st.setTruckReturnStatus(status),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        TextField(
          controller: _notesCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Remaining Stock / Return Notes (Optional)',
            hintText: 'e.g. Empty truck, blankets folded, 2 dining chairs returned',
          ),
        ),
        const SizedBox(height: 12),

        SbdCheckRow(
          title: 'Take Truck Return Photo',
          subtitle: st.truckReturnPhotoSaved
              ? 'Return photo saved — tap to retake'
              : 'Capture cargo bay parked at warehouse (Required)',
          checked: st.truckReturnPhotoSaved,
          leadingIcon: Icons.camera_alt_outlined,
          trailingIcon: Icons.camera_alt_rounded,
          onTap: () => _captureReturnPhoto(context, st),
        ),

        if (st.truckReturnPhotoRef != null &&
            st.truckReturnPhotoRef!.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GestureDetector(
              onTap: () => showFullScreenPhotoViewer(
                context,
                source: st.truckReturnPhotoRef!,
                title: 'Truck Return Photo',
                subtitle: st.truckName,
                headers: st.api.authImageHeaders,
              ),
              child: Stack(
                children: [
                  SbdSmartImage(
                    source: st.truckReturnPhotoRef,
                    width: double.infinity,
                    height: 170,
                    borderRadius: BorderRadius.circular(16),
                    headers: st.api.authImageHeaders,
                  ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: SbdBadge(
                      text: 'Tap to zoom',
                      bg: Colors.black.withOpacity(0.72),
                      fg: Colors.white,
                      icon: Icons.zoom_in_rounded,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        // U15: Overnight choice for completed future-day pickups
        ...() {
          final futurePks = st.pickups
              .where((p) => p.isFutureJob && p.completed)
              .toList();
          if (futurePks.isEmpty) return <Widget>[];
          return <Widget>[
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SbdColors.purpleSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: SbdColors.purple, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Keeps for Tomorrow\'s Job',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: SbdColors.purple,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...futurePks.map((fp) {
                    final unloadSelected =
                        fp.crewOvernightChoice == 'unload_warehouse';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Keeps from ${fp.address} (${fp.items.length} items): leave on truck or unload at warehouse?',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(
                                    child: Text('Leave on Truck'),
                                  ),
                                  selected: !unloadSelected,
                                  selectedColor: SbdColors.purple,
                                  labelStyle: TextStyle(
                                    color: !unloadSelected ? Colors.white : null,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) => st.savePickupOvernightChoice(
                                      fp, 'stay_on_truck'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(
                                    child: Text('Unload Warehouse'),
                                  ),
                                  selected: unloadSelected,
                                  selectedColor: SbdColors.cobalt,
                                  labelStyle: TextStyle(
                                    color: unloadSelected ? Colors.white : null,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) => st.savePickupOvernightChoice(
                                      fp, 'unload_warehouse'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ];
        }(),

        const SizedBox(height: 8),

        if (st.shiftEnd != null)
          SbdBigButton(
            label: 'Reopen Shift',
            icon: Icons.replay_rounded,
            tone: BigButtonTone.cobalt,
            onPressed: st.reopenShift,
          )
        else
          SbdBigButton(
            label: 'End Shift & Clock Out',
            icon: Icons.flag_rounded,
            tone: st.truckReturnPhotoSaved
                ? BigButtonTone.emerald
                : BigButtonTone.obsidian,
            onPressed: st.truckReturnPhotoSaved ? st.endShift : null,
          ),
      ],
    );
  }
}
