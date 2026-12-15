import 'package:flutter/material.dart';
import '../models/crew_models.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';

class DayOverviewScreen extends StatelessWidget {
  const DayOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = CrewStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalUnits =
        st.warehouseItems.fold<int>(0, (sum, w) => sum + w.requiredQty);
    final estFillPct = totalUnits == 0 ? 0 : (totalUnits * 9).clamp(20, 95);

    return RefreshIndicator(
      onRefresh: st.loadRunForActiveDate,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DAY OVERVIEW',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: SbdColors.cobalt,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Route & Truck Capacity',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    st.go(st.prevScreenBeforeOverview ?? CrewScreen.home),
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('Back'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 5-Day Schedule Strip (from /api/crew_app.php?action=week)
          if (st.weekCounts.isNotEmpty) ...[
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 5,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final d = DateTime.now().add(Duration(days: idx));
                  const dows = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                  final ymd =
                      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                  final info = st.weekCounts[ymd];
                  final stopCnt = info?['stops'] ?? 0;
                  final selected = (idx == 0 && !st.viewingTomorrow) ||
                      (idx == 1 && st.viewingTomorrow);
                  final tappable = idx == 0 || idx == 1;
                  return InkWell(
                    onTap: tappable
                        ? () {
                            if ((idx == 1) != st.viewingTomorrow) {
                              st.toggleTomorrow();
                            }
                          }
                        : null,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 78,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? SbdColors.cobalt
                            : (isDark
                                ? SbdColors.surfaceDark
                                : SbdColors.surfaceLight),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? SbdColors.cobalt
                              : (isDark
                                  ? SbdColors.borderDark
                                  : SbdColors.borderLight),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            idx == 0
                                ? 'Today'
                                : (idx == 1 ? 'Tmrw' : dows[d.weekday - 1]),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? Colors.white
                                  : (isDark
                                      ? SbdColors.mutedDark
                                      : SbdColors.mutedLight),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$stopCnt stop${stopCnt == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? Colors.white
                                  : (stopCnt > 0
                                      ? (isDark
                                          ? Colors.white
                                          : SbdColors.obsidian)
                                      : SbdColors.mutedLight),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Truck Capacity Strip
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Estimated Truck Space',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '$estFillPct% Full · ${st.stops.length} Stop${st.stops.length == 1 ? '' : 's'}, ${st.pickups.length} Pickup${st.pickups.length == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? SbdColors.mutedDark
                              : SbdColors.mutedLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Row(
                      children: [
                        if (estFillPct > 0)
                          Expanded(
                            flex: estFillPct,
                            child: const ColoredBox(
                              color: SbdColors.cobalt,
                              child: SizedBox(height: 10),
                            ),
                          ),
                        if (100 - estFillPct > 0)
                          Expanded(
                            flex: 100 - estFillPct,
                            child: const ColoredBox(
                              color: Color(0xFFE2E8F0),
                              child: SizedBox(height: 10),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Pickup Cards
          ...List.generate(st.pickups.length, (i) {
            final pk = st.pickups[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () {
                  st.activePickupIndex = i;
                  st.go(CrewScreen.pickupFlow);
                },
                borderRadius: BorderRadius.circular(20),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: SbdColors.purpleSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            color: SbdColors.purple,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SbdBadge(
                                text: pk.completed
                                    ? 'Pickup Completed'
                                    : 'Property / Supplier Pickup',
                                bg: pk.completed
                                    ? SbdColors.emeraldSoft
                                    : SbdColors.purpleSoft,
                                fg: pk.completed
                                    ? SbdColors.emeraldDark
                                    : SbdColors.purple,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                pk.address,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${pk.contactName} · ${pk.items.length} item${pk.items.length == 1 ? '' : 's'}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isDark
                                      ? SbdColors.mutedDark
                                      : SbdColors.mutedLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            color: SbdColors.mutedLight),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),

          // Job Cards
          if (st.stops.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.route_outlined,
                        size: 40, color: SbdColors.mutedLight),
                    const SizedBox(height: 8),
                    const Text(
                      'No stops assigned for this date',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pull down to refresh or check Tomorrow\'s Run.',
                      style: TextStyle(
                        fontSize: 13,
                        color:
                            isDark ? SbdColors.mutedDark : SbdColors.mutedLight,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(st.stops.length, (i) {
              final s = st.stops[i];
              final isInstall = s.type == 'Install';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () {
                    st.activeStopIndex = i;
                    st.go(CrewScreen.stopFlow);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              SbdBadge(
                                text:
                                    'STOP #${s.stopOrder} · ${s.type.toUpperCase()} · ${s.sizeLabel.toUpperCase()}',
                                bg: isInstall
                                    ? SbdColors.cobaltSoft
                                    : SbdColors.goldSoft,
                                fg: isInstall
                                    ? SbdColors.cobalt
                                    : SbdColors.goldDark,
                              ),
                              Text(
                                s.status == 'Departed'
                                    ? 'DONE ✓'
                                    : 'ETA ${s.eta}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: s.status == 'Departed'
                                      ? SbdColors.emerald
                                      : (isDark
                                          ? SbdColors.mutedDark
                                          : SbdColors.mutedLight),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.address,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Client: ${s.clientName} · ${s.items.length} items · ${s.rooms.length} rooms',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? SbdColors.mutedDark
                                  : SbdColors.mutedLight,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(
                                Icons.key_outlined,
                                size: 16,
                                color: SbdColors.cobalt,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Access: ${s.accessType} (Code hidden until on-site)',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (s.stylistName != null &&
                                  s.stylistName!.isNotEmpty)
                                TextButton.icon(
                                  onPressed: (s.stylistPhone != null &&
                                          s.stylistPhone!.isNotEmpty)
                                      ? () => DeviceServices.dialPhone(
                                            context,
                                            s.stylistPhone!,
                                          )
                                      : null,
                                  icon: const Icon(Icons.phone_outlined,
                                      size: 14),
                                  label: Text(
                                    'Stylist: ${s.stylistName!.split(' ').first}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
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
          const SizedBox(height: 6),
          if (st.stops.isNotEmpty || st.warehouseItems.isNotEmpty)
            SbdBigButton(
              label: st.allWarehouseLoaded
                  ? 'Go to Checklist 1'
                  : 'Start Loading Truck',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => st.go(
                st.allWarehouseLoaded
                    ? CrewScreen.checklist1
                    : CrewScreen.loadTruck,
              ),
            ),
        ],
      ),
    );
  }
}
