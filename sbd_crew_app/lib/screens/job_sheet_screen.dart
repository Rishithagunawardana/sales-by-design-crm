import 'package:flutter/material.dart';
import '../models/crew_models.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

/// U17: Read-Only Job Sheet Tab accessible from every screen
class JobSheetScreen extends StatefulWidget {
  const JobSheetScreen({super.key});

  @override
  State<JobSheetScreen> createState() => _JobSheetScreenState();
}

class _JobSheetScreenState extends State<JobSheetScreen> {
  int _selectedIdx = 0;

  @override
  Widget build(BuildContext context) {
    final st = CrewStateScope.of(context);
    final backTarget = st.prevScreenBeforeJobSheet ?? CrewScreen.home;

    if (st.stops.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.assignment_outlined,
                size: 48, color: SbdColors.mutedLight),
            const SizedBox(height: 12),
            const Text(
              'No jobs on this run yet',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            SbdBigButton(
              label: 'Back to My Step',
              icon: Icons.arrow_back_rounded,
              tone: BigButtonTone.cobalt,
              onPressed: () => st.go(backTarget),
            ),
          ],
        ),
      );
    }

    final stop = st.stops[_selectedIdx.clamp(0, st.stops.length - 1)];
    final safeAccess = stop.status == 'Arrived'
        ? '${stop.accessType}: ${stop.keysafeCode} — ${stop.accessInstructions}'
        : (stop.accessInstructionsMasked.isNotEmpty
            ? stop.accessInstructionsMasked
            : '${stop.accessType} (Code hidden until Arrived)');

    // Collect pickup items linked to this stop's jobId
    final linkedPickups = st.pickups
        .where((p) => stop.jobId == null || p.jobId == null || p.jobId == stop.jobId)
        .toList();

    // Combine rooms from warehouse items and pickup items
    final roomNames = <String>{
      ...stop.rooms,
      for (final pk in linkedPickups)
        for (final pi in pk.items)
          if (pi.roomName.trim().isNotEmpty) pi.roomName.trim(),
    }.toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'READ-ONLY JOB SHEET',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: SbdColors.emerald,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stop.address,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => st.go(backTarget),
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text('Back'),
              style: ElevatedButton.styleFrom(
                backgroundColor: SbdColors.cobalt,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (st.stops.length > 1) ...[
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: st.stops.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text('Job ${st.stops[i].stopOrder}: ${st.stops[i].suburb}'),
                selected: i == _selectedIdx,
                selectedColor: SbdColors.obsidian,
                labelStyle: TextStyle(
                  color: i == _selectedIdx ? Colors.white : null,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                onSelected: (_) => setState(() => _selectedIdx = i),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${stop.stylistName != null && stop.stylistName!.isNotEmpty ? 'Stylist: ${stop.stylistName} · ' : ''}Client: ${stop.clientName} · ETA ${stop.eta}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Access: $safeAccess',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: SbdColors.mutedLight,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Rooms in order with warehouse + locked pickup items
        ...roomNames.map((r) {
          final rItems = stop.items.where((it) => it.room == r).toList();
          final rPickupEntries = <({PickupStop pk, PickupItem item})>[
            for (final pk in linkedPickups)
              for (final pi in pk.items)
                if ((pi.roomName.trim().isEmpty ? 'General' : pi.roomName.trim()) == r)
                  (pk: pk, item: pi),
          ];
          final totalInRoom = rItems.length + rPickupEntries.length;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$r ($totalInRoom item${totalInRoom == 1 ? '' : 's'})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const Divider(),
                  ...rItems.map((it) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: (it.imageUrl != null &&
                                      it.imageUrl!.isNotEmpty)
                                  ? () => showFullScreenPhotoViewer(
                                        context,
                                        source: it.imageUrl!,
                                        title: it.name,
                                        subtitle: r,
                                        headers: st.api.authImageHeaders,
                                      )
                                  : null,
                              child: SbdSmartImage(
                                source: it.imageUrl,
                                width: 58,
                                height: 58,
                                borderRadius: BorderRadius.circular(10),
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
                                    it.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    it.notes,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: SbdColors.mutedLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SbdBadge(
                              text: it.placed
                                  ? 'Placed'
                                  : (it.notPlaced ? 'Skipped' : 'Warehouse'),
                              bg: it.placed
                                  ? SbdColors.emeraldSoft
                                  : (it.notPlaced
                                      ? SbdColors.crimsonSoft
                                      : SbdColors.cobaltSoft),
                              fg: it.placed
                                  ? SbdColors.emeraldDark
                                  : (it.notPlaced
                                      ? SbdColors.crimson
                                      : SbdColors.cobalt),
                            ),
                          ],
                        ),
                      )),
                  ...rPickupEntries.map((entry) {
                    final pi = entry.item;
                    final pk = entry.pk;
                    final statusLabel = pi.collected
                        ? 'On the truck'
                        : (pi.notThere ? 'Not there' : 'Not collected yet');
                    return Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: SbdColors.purpleSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: SbdColors.purple.withOpacity(0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: (pi.imageUrl != null &&
                                    pi.imageUrl!.isNotEmpty)
                                ? () => showFullScreenPhotoViewer(
                                      context,
                                      source: pi.imageUrl!,
                                      title: pi.name,
                                      subtitle: 'From pickup · ${pk.address}',
                                      headers: st.api.authImageHeaders,
                                    )
                                : null,
                            child: SbdSmartImage(
                              source: pi.imageUrl,
                              width: 52,
                              height: 52,
                              borderRadius: BorderRadius.circular(10),
                              headers: st.api.authImageHeaders,
                              fallbackIcon: Icons.inventory_2_outlined,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${pi.name} (×${pi.qty})',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'From pickup · ${pk.address}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: SbdColors.purple,
                                  ),
                                ),
                                Text(
                                  'Status: $statusLabel (read-only)',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: SbdColors.mutedLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        }),

        SbdBigButton(
          label: 'Back to My Step',
          icon: Icons.arrow_back_rounded,
          tone: BigButtonTone.cobalt,
          onPressed: () => st.go(backTarget),
        ),
      ],
    );
  }
}
