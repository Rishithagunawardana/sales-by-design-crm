import 'package:flutter/material.dart';
import '../models/crew_models.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

class Checklist1Screen extends StatefulWidget {
  const Checklist1Screen({super.key});

  @override
  State<Checklist1Screen> createState() => _Checklist1ScreenState();
}

class _Checklist1ScreenState extends State<Checklist1Screen> {
  final DateTime _openedAt = DateTime.now();

  Future<void> _captureTruckPhoto(BuildContext context, CrewState st) async {
    if (st.viewingTomorrow) return;
    final photo = await DeviceServices.captureOrPickPhoto(
      context,
      title: 'Loaded Truck Photo (Doors Open)',
    );
    if (photo != null) {
      await st.saveCl1TruckPhoto(photo);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Loaded truck photo captured & saved.'),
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
    final leftCount = st.cl1.values.where((v) => !v).length;
    final truckPhotoDone = st.cl1['truck_photo'] ?? false;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CHECKLIST 1 OF 3',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: SbdColors.emerald,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Leaving the Warehouse',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: () => st.go(CrewScreen.loadTruck),
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text('Load List'),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        const SbdCheckRow(
          title: 'All items for chosen jobs are on the truck',
          subtitle: 'Automatic from load-out',
          checked: true,
          leadingIcon: Icons.inventory_rounded,
        ),
        SbdCheckRow(
          title: 'Load is secured',
          subtitle: 'Straps on, fragile pieces wrapped or blanketed',
          checked: st.cl1['load_secured'] ?? false,
          leadingIcon: Icons.shield_outlined,
          onTap: () => st.toggleCl1('load_secured'),
        ),

        // Real Photo Capture Row + Live Preview
        SbdCheckRow(
          title: 'Photo of loaded truck with doors open',
          subtitle: truckPhotoDone
              ? 'Photo captured — tap to retake'
              : 'Tap to take real photo (Required)',
          checked: truckPhotoDone,
          leadingIcon: Icons.camera_alt_outlined,
          trailingIcon: Icons.camera_alt_rounded,
          onTap: () => _captureTruckPhoto(context, st),
        ),
        if (st.loadedTruckPhotoRef != null &&
            st.loadedTruckPhotoRef!.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => showFullScreenPhotoViewer(
                context,
                source: st.loadedTruckPhotoRef!,
                title: 'Loaded Truck Photo',
                subtitle: '${st.truckName} · Checklist 1',
                headers: st.api.authImageHeaders,
              ),
              child: Stack(
                children: [
                  SbdSmartImage(
                    source: st.loadedTruckPhotoRef,
                    width: double.infinity,
                    height: 150,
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

        SbdCheckRow(
          title: 'Equipment on board',
          subtitle: 'Trolley, blankets, straps, cleaning kit',
          checked: st.cl1['equipment_on_board'] ?? false,
          leadingIcon: Icons.handyman_outlined,
          onTap: () => st.toggleCl1('equipment_on_board'),
        ),
        SbdCheckRow(
          title: 'Truck safety check',
          subtitle: 'Fuel, tyres, lights, and no new damage',
          checked: st.cl1['truck_check'] ?? false,
          leadingIcon: Icons.local_shipping_outlined,
          onTap: () => st.toggleCl1('truck_check'),
        ),
        SbdCheckRow(
          title: 'Access details checked for every stop',
          subtitle: 'Review masked access summary below',
          checked: st.cl1['access_checked'] ?? false,
          leadingIcon: Icons.key_outlined,
          onTap: () => st.toggleCl1('access_checked'),
        ),
        SbdCheckRow(
          title: 'Pickups on this run (${st.pickups.length}) checked',
          subtitle: st.pickups.isEmpty
              ? 'No pickups scheduled — tap to confirm'
              : 'Address and items to collect verified',
          checked: st.cl1['pickups_checked'] ?? false,
          leadingIcon: Icons.storefront_outlined,
          onTap: () => st.toggleCl1('pickups_checked'),
        ),

        const SizedBox(height: 6),

        // Masked Access Summary Card
        if (st.stops.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 17, color: SbdColors.cobalt),
                      SizedBox(width: 6),
                      Text(
                        'Access Summary (Codes hidden until Arrived)',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...st.stops.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? SbdColors.canvasDark
                                : SbdColors.canvasLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Stop #${s.stopOrder}: ${s.address}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                s.accessInstructionsMasked.isNotEmpty
                                    ? s.accessInstructionsMasked
                                    : '${s.accessType} · Verified on file',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? SbdColors.mutedDark
                                      : SbdColors.mutedLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),

        SbdBigButton(
          label: leftCount > 0
              ? '$leftCount check${leftCount == 1 ? '' : 's'} remaining'
              : 'Leave Warehouse',
          trailingIcon: leftCount > 0
              ? Icons.pending_actions_rounded
              : Icons.arrow_forward_rounded,
          tone: leftCount > 0 ? BigButtonTone.gold : BigButtonTone.emerald,
          onPressed: leftCount > 0
              ? null
              : () async {
                  // R5: No fake ticks guard if completed in under 10 seconds
                  final elapsed =
                      DateTime.now().difference(_openedAt).inSeconds;
                  if (elapsed < 10) {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Quick safety double-check'),
                        content: const Text(
                          'You ticked through Checklist 1 very quickly. Confirm straps, loaded truck photo, and access details are all physically verified?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Review Again'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Yes, All Verified'),
                          ),
                        ],
                      ),
                    );
                    if (ok != true) return;
                  }
                  st.finishChecklist1();
                },
        ),
      ],
    );
  }
}
