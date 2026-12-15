import 'package:flutter/material.dart';
import '../models/crew_models.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

/// U16: Start-of-Day "Check the Truck" Screen (before Load when truck is not empty)
class CheckTruckScreen extends StatelessWidget {
  const CheckTruckScreen({super.key});

  void _showMissingDialog(
    BuildContext context,
    CrewState st,
    TruckContentItem item,
  ) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Missing: ${item.name}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Is this item still at the warehouse, or should we alert Office & Stylist?',
                style: TextStyle(fontSize: 13, color: SbdColors.mutedLight),
              ),
              const SizedBox(height: 16),
              SbdBigButton(
                label: 'At Warehouse — Re-add to Load List',
                icon: Icons.warehouse_outlined,
                tone: BigButtonTone.cobalt,
                onPressed: () {
                  Navigator.pop(ctx);
                  st.markTruckItemMissing(item, atWarehouse: true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Re-added to today\'s load list'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              SbdBigButton(
                label: 'Not Found — Alert Office & Stylist',
                icon: Icons.notification_important_outlined,
                tone: BigButtonTone.crimson,
                onPressed: () {
                  Navigator.pop(ctx);
                  st.markTruckItemMissing(item, atWarehouse: false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Office & Stylist alerted'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showExtraItemSheet(BuildContext context, CrewState st) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
              'Something Extra on Truck',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Describe the extra piece — it will be logged as Unsorted for the warehouse and Office will be notified.',
              style: TextStyle(fontSize: 13, color: SbdColors.mutedLight),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Item Description',
                hintText: 'e.g. Round timber side table',
              ),
            ),
            const SizedBox(height: 14),
            SbdBigButton(
              label: 'Log Extra Item',
              icon: Icons.add_circle_outline_rounded,
              tone: BigButtonTone.cobalt,
              onPressed: () {
                final text = ctrl.text.trim();
                if (text.isEmpty) return;
                Navigator.pop(ctx);
                st.reportExtraTruckItem(text);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Logged as Unsorted extra item — Office notified'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = CrewStateScope.of(context);
    final active = st.activeTruckContents;
    final forToday = active.where((i) => i.group == 'for_today').toList();
    final moveOther = active.where((i) => i.group == 'move_other_truck').toList();
    final unloadFirst = active.where((i) => i.group == 'unload_first').toList();
    final staysOn = active.where((i) => i.group == 'stays_on').toList();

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
                    'START OF DAY · CHECK TRUCK',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: SbdColors.cobalt,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    active.isEmpty
                        ? '${st.truckName} is Empty'
                        : 'Check the Truck (${active.length} on board)',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Refresh Truck Contents',
              onPressed: st.truckContentsLoading ? null : st.loadTruckContents,
              icon: st.truckContentsLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (active.isEmpty)
          Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: const [
                  Icon(Icons.check_circle_rounded,
                      color: SbdColors.emerald, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No carryover stock or rejects recorded on this truck. You are clear to start loading!',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        if (forToday.isNotEmpty)
          _groupCard(
            context,
            st,
            title: 'For Today — Leave On (${forToday.length})',
            borderColor: SbdColors.emerald,
            bgColor: SbdColors.emeraldSoft,
            titleColor: SbdColors.emeraldDark,
            items: forToday,
          ),

        if (moveOther.isNotEmpty)
          _groupCard(
            context,
            st,
            title: 'Move to Another Truck (${moveOther.length})',
            borderColor: SbdColors.gold,
            bgColor: SbdColors.goldSoft,
            titleColor: SbdColors.goldDark,
            items: moveOther,
          ),

        if (unloadFirst.isNotEmpty) ...[
          _groupCard(
            context,
            st,
            title: 'Unload First — Rejects & Unplanned (${unloadFirst.length})',
            borderColor: SbdColors.crimson,
            bgColor: SbdColors.crimsonSoft,
            titleColor: SbdColors.crimsonDark,
            items: unloadFirst,
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: SbdBigButton(
              label: 'Unloaded (${unloadFirst.length})',
              icon: Icons.check_circle_outline_rounded,
              tone: BigButtonTone.gold,
              onPressed: () {
                st.unloadFirstGroup();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unloaded back to warehouse section'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ),
        ],

        if (staysOn.isNotEmpty)
          _groupCard(
            context,
            st,
            title: 'Stays On for a Later Day (${staysOn.length})',
            borderColor: SbdColors.cobalt,
            bgColor: SbdColors.cobaltSoft,
            titleColor: SbdColors.cobalt,
            items: staysOn,
          ),

        SbdBigButton(
          label: 'All Checked — Open Load',
          trailingIcon: Icons.arrow_forward_rounded,
          tone: BigButtonTone.emerald,
          onPressed: st.markTruckCheckedAndOpenLoad,
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton.icon(
            onPressed: () => _showExtraItemSheet(context, st),
            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
            label: const Text('Something extra on truck'),
          ),
        ),
      ],
    );
  }

  Widget _groupCard(
    BuildContext context,
    CrewState st, {
    required String title,
    required Color borderColor,
    required Color bgColor,
    required Color titleColor,
    required List<TruckContentItem> items,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 8),
          ...items.map((it) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: (it.photoUrl != null && it.photoUrl!.isNotEmpty)
                          ? () => showFullScreenPhotoViewer(
                                context,
                                source: it.photoUrl!,
                                title: it.name,
                                subtitle: it.destination,
                                headers: st.api.authImageHeaders,
                              )
                          : null,
                      child: SbdSmartImage(
                        source: it.photoUrl,
                        width: 48,
                        height: 48,
                        borderRadius: BorderRadius.circular(8),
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
                            '${it.name} (×${it.qty})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            it.destination,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SbdColors.mutedLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showMissingDialog(context, st, it),
                      child: const Text(
                        'Missing?',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SbdColors.crimson,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
