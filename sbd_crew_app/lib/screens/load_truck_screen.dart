import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/crew_models.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

class LoadTruckScreen extends StatefulWidget {
  const LoadTruckScreen({super.key});

  @override
  State<LoadTruckScreen> createState() => _LoadTruckScreenState();
}

class _LoadTruckScreenState extends State<LoadTruckScreen> {
  String _selectedBay = 'All';

  void _showFitSheet(BuildContext context, CrewState st, WarehouseItem item) {
    final options = ['Fit easily', 'Tight fit', "Didn't fit"];
    final noteCtrl = TextEditingController();
    String selected = item.fitResult ?? options.first;
    PickedPhoto? fitPhoto;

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
                  Text(
                    'Truck Fit · ${item.name}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: options.map((opt) {
                      final active = selected == opt;
                      final color = opt == "Didn't fit"
                          ? SbdColors.crimson
                          : (opt == 'Tight fit'
                              ? SbdColors.gold
                              : SbdColors.emerald);
                      return ChoiceChip(
                        label: Text(opt),
                        selected: active,
                        selectedColor: color,
                        labelStyle: TextStyle(
                          color: active ? Colors.white : null,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setModalState(() => selected = opt),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Optional note for stylist/dispatch...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await DeviceServices.captureOrPickPhoto(
                        ctx,
                        title: 'Attach Fit Photo',
                      );
                      if (picked != null) {
                        setModalState(() => fitPhoto = picked);
                      }
                    },
                    icon: Icon(
                      fitPhoto != null
                          ? Icons.check_circle_rounded
                          : Icons.add_a_photo_outlined,
                      size: 18,
                      color: fitPhoto != null ? SbdColors.emerald : null,
                    ),
                    label: Text(
                      fitPhoto != null
                          ? 'Photo Attached (Tap to Retake)'
                          : 'Attach Fit Photo (Optional)',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if (fitPhoto != null) ...[
                    const SizedBox(height: 8),
                    SbdSmartImage(
                      source: fitPhoto!.localPath,
                      width: double.infinity,
                      height: 110,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SbdBigButton(
                    label: 'Save Fit Result',
                    tone: selected == "Didn't fit"
                        ? BigButtonTone.crimson
                        : BigButtonTone.emerald,
                    onPressed: () {
                      st.recordWarehouseFit(
                        item,
                        selected,
                        note: noteCtrl.text.trim(),
                        photo: fitPhoto,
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

  @override
  Widget build(BuildContext context) {
    final st = CrewStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dynamicBays = st.warehouseItems
        .map((w) => w.bay)
        .where((b) => b.trim().isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final bays = ['All', ...dynamicBays];
    if (!bays.contains(_selectedBay)) {
      _selectedBay = 'All';
    }
    final items = _selectedBay == 'All'
        ? st.warehouseItems
        : st.warehouseItems.where((w) => w.bay == _selectedBay).toList();
    final remaining = st.warehouseItems.where((w) => !w.isResolved).length;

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
                  'WAREHOUSE LOAD-OUT',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: SbdColors.emerald,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Load the Truck',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            OutlinedButton(
              onPressed: () => st.go(CrewScreen.dayOverview),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Preview'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Sorted in reverse stop order (last stop loaded first). Tap item to count loaded qty, tap photo to zoom.',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? SbdColors.mutedDark : SbdColors.mutedLight,
          ),
        ),
        const SizedBox(height: 14),

        // U23: Keys at Warehouse Required Load Tick
        if (st.hasKeysAtWarehouseStops) ...[
          Card(
            color: isDark
                ? SbdColors.cobalt.withOpacity(0.18)
                : const Color(0xFFEFF6FF),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: st.keysAtWarehouseTicked
                    ? SbdColors.emerald
                    : SbdColors.cobalt,
                width: 1.5,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticFeedback.lightImpact();
                st.toggleKeysAtWarehouse();
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: st.keysAtWarehouseTicked
                            ? SbdColors.emerald
                            : SbdColors.cobalt,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        st.keysAtWarehouseTicked
                            ? Icons.check_rounded
                            : Icons.vpn_key_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Keys at Warehouse (U23)',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: st.keysAtWarehouseTicked
                                  ? SbdColors.emerald
                                  : SbdColors.cobalt,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            st.keysAtWarehouseTicked
                                ? 'Keys collected from warehouse key board'
                                : 'Required: Collect property keys from warehouse key board before leaving',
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
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (st.warehouseItems.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.inventory_2_outlined,
                      size: 40, color: SbdColors.mutedLight),
                  const SizedBox(height: 8),
                  const Text(
                    'No warehouse items on this run',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Proceed directly to Checklist 1 when ready.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? SbdColors.mutedDark : SbdColors.mutedLight,
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          // Bay Filter Chips
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: bays.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final bay = bays[i];
                final active = _selectedBay == bay;
                return ChoiceChip(
                  label: Text(bay),
                  selected: active,
                  onSelected: (_) => setState(() => _selectedBay = bay),
                  selectedColor: SbdColors.obsidian,
                  labelStyle: TextStyle(
                    color: active
                        ? Colors.white
                        : (isDark ? Colors.white : SbdColors.obsidian),
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // Warehouse Item Tiles
          ...items.map((item) {
            final loaded = item.isFullyLoaded;
            final partial = item.isPartial;
            final bg = loaded
                ? (isDark
                    ? SbdColors.emeraldDark.withOpacity(0.32)
                    : SbdColors.emeraldSoft)
                : (partial
                    ? (isDark
                        ? SbdColors.goldDark.withOpacity(0.28)
                        : SbdColors.goldSoft)
                    : (isDark ? SbdColors.surfaceDark : SbdColors.surfaceLight));
            final border = loaded
                ? SbdColors.emerald
                : (partial
                    ? SbdColors.gold
                    : (isDark ? SbdColors.borderDark : SbdColors.borderLight));

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: bg,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    st.tapWarehouseItem(item);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: border,
                        width: (loaded || partial) ? 1.8 : 1.1,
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
                                    subtitle:
                                        '${item.bay} · ${item.stopLabel} · ${item.dimensions ?? item.room}',
                                    headers: st.api.authImageHeaders,
                                  )
                              : null,
                          child: Stack(
                            children: [
                              SbdSmartImage(
                                source: item.imageUrl,
                                width: 58,
                                height: 58,
                                borderRadius: BorderRadius.circular(12),
                                headers: st.api.authImageHeaders,
                                fallbackIcon: Icons.weekend_outlined,
                                fallbackIconColor: loaded
                                    ? SbdColors.emerald
                                    : (isDark
                                        ? SbdColors.mutedDark
                                        : SbdColors.obsidian),
                              ),
                              if (item.imageUrl != null &&
                                  item.imageUrl!.isNotEmpty)
                                Positioned(
                                  right: 3,
                                  bottom: 3,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.6),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(
                                      Icons.zoom_in_rounded,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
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
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${item.bay} · ${item.stopLabel} · ${item.room}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? SbdColors.mutedDark
                                      : SbdColors.mutedLight,
                                ),
                              ),
                              if (item.dimensions != null ||
                                  item.fitResult != null ||
                                  item.updatedAfterRun) ...[
                                const SizedBox(height: 5),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    if (item.dimensions != null)
                                      Text(
                                        item.dimensions!,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? SbdColors.mutedDark
                                              : SbdColors.mutedLight,
                                        ),
                                      ),
                                    if (item.fitResult != null)
                                      SbdBadge(
                                        text: item.fitResult!,
                                        bg: item.fitResult == "Didn't fit"
                                            ? SbdColors.crimsonSoft
                                            : SbdColors.goldSoft,
                                        fg: item.fitResult == "Didn't fit"
                                            ? SbdColors.crimson
                                            : SbdColors.goldDark,
                                      ),
                                    if (item.updatedAfterRun)
                                      const SbdBadge(
                                        text: 'UPDATED',
                                        bg: SbdColors.cobaltSoft,
                                        fg: SbdColors.cobalt,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: loaded
                                    ? SbdColors.emerald
                                    : (partial
                                        ? SbdColors.gold
                                        : SbdColors.obsidian),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${item.loadedQty}/${item.requiredQty}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            GestureDetector(
                              onTap: () => _showFitSheet(context, st, item),
                              child: const Text(
                                'Fit?',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: SbdColors.cobalt,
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
        ],
        const SizedBox(height: 10),

        // Bottom Big Button
        SbdBigButton(
          label: remaining > 0
              ? '$remaining item${remaining == 1 ? '' : 's'} left to load'
              : 'All Loaded — Checklist 1',
          trailingIcon: remaining > 0
              ? Icons.inventory_2_outlined
              : Icons.arrow_forward_rounded,
          tone: remaining > 0 ? BigButtonTone.gold : BigButtonTone.emerald,
          onPressed: () {
            if (remaining == 0) {
              st.go(CrewScreen.checklist1);
            } else if (_selectedBay != 'All') {
              setState(() => _selectedBay = 'All');
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      '$remaining item${remaining == 1 ? '' : 's'} still unloaded — tap each item to count or tap Fit? if it doesn\'t fit.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
        ),
        if (remaining > 0) ...[
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () => st.go(CrewScreen.checklist1),
              child: const Text(
                'Proceed to Checklist 1 anyway (partial load)',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
