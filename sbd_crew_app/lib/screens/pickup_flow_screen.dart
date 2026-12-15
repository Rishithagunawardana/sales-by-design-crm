import 'package:flutter/material.dart';
import '../models/crew_models.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

class PickupFlowScreen extends StatelessWidget {
  const PickupFlowScreen({super.key});

  void _showSkipPickupDialog(BuildContext context, CrewState st) {
    final reasons = [
      'Supplier closed / nobody on site',
      'Items not ready for collection',
      'Truck full — defer to second trip',
      'Cancelled by stylist / office',
    ];
    String selected = reasons.first;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Skip This Pickup',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Dispatch & the assigned stylist will be notified automatically.',
                      style:
                          TextStyle(fontSize: 13, color: SbdColors.mutedLight),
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
                      label: 'Confirm Skip Pickup',
                      tone: BigButtonTone.crimson,
                      onPressed: () {
                        Navigator.pop(ctx);
                        st.skipPickup(selected);
                      },
                    ),
                  ],
                ),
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
    final pk = st.currentPickup;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (pk == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inventory_2_outlined,
                size: 48, color: SbdColors.mutedLight),
            const SizedBox(height: 12),
            const Text(
              'No pickups assigned on this run',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            SbdBigButton(
              label: 'Continue to Job Stops',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => st.go(
                st.hasStops ? CrewScreen.stopFlow : CrewScreen.endOfDay,
              ),
            ),
          ],
        ),
      );
    }

    final remaining = pk.items.where((i) => !i.collected && !i.notThere).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SbdBadge(
              text: st.pickups.length > 1
                  ? 'PICKUP ${st.activePickupIndex + 1} OF ${st.pickups.length}'
                  : 'SUPPLIER / PROPERTY PICKUP',
              bg: SbdColors.purpleSoft,
              fg: SbdColors.purple,
              icon: Icons.inventory_2_outlined,
            ),
            if (pk.arrived)
              SbdBadge(
                text: pk.arrivedAt != null
                    ? 'ON-SITE · ${pk.arrivedAt}'
                    : 'ON-SITE',
                bg: SbdColors.emeraldSoft,
                fg: SbdColors.emeraldDark,
                icon: Icons.location_on_rounded,
              ),
          ],
        ),
        if (st.pickups.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: st.pickups.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final item = st.pickups[i];
                final selected = i == st.activePickupIndex;
                return ChoiceChip(
                  label: Text(
                    'Pickup ${i + 1}${item.completed ? ' ✓' : (item.skipped ? ' (Skipped)' : '')}',
                  ),
                  selected: selected,
                  selectedColor: SbdColors.purple,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : null,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) {
                    st.activePickupIndex = i;
                    st.go(CrewScreen.pickupFlow);
                  },
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: SbdColors.purple, width: 1.6),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pk.address,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  pk.phone.isNotEmpty
                      ? '${pk.contactName} · ${pk.phone}'
                      : pk.contactName,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: isDark ? SbdColors.mutedDark : SbdColors.mutedLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if ((pk.arrived && pk.accessDetails.isNotEmpty) ||
                    (!pk.arrived &&
                        (pk.hasKeysafeCode ||
                            pk.accessDetailsMasked.isNotEmpty))) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: pk.arrived
                          ? SbdColors.emeraldSoft
                          : (isDark
                              ? SbdColors.canvasDark
                              : SbdColors.purpleSoft.withOpacity(0.6)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          pk.arrived
                              ? Icons.lock_open_rounded
                              : Icons.lock_outline_rounded,
                          size: 16,
                          color: pk.arrived
                              ? SbdColors.emeraldDark
                              : SbdColors.purple,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            pk.arrived
                                ? pk.accessDetails
                                : (pk.hasKeysafeCode
                                    ? 'Keysafe code on file — shown when you tap I\'ve Arrived'
                                    : pk.accessDetailsMasked),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              DeviceServices.openNavigation(context, pk.address),
                          icon: const Icon(Icons.navigation_rounded, size: 18),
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
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: pk.phone.isEmpty
                              ? null
                              : () => DeviceServices.dialPhone(context, pk.phone),
                          icon: const Icon(Icons.phone_outlined, size: 18),
                          label: const Text('Call'),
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
                const SizedBox(height: 18),
                ...pk.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: item.collected
                            ? (isDark
                                ? SbdColors.emeraldDark.withOpacity(0.32)
                                : SbdColors.emeraldSoft)
                            : (item.notThere
                                ? SbdColors.crimsonSoft
                                : (isDark
                                    ? SbdColors.canvasDark
                                    : SbdColors.canvasLight)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: item.collected
                              ? SbdColors.emerald
                              : (item.notThere
                                  ? SbdColors.crimson
                                  : (isDark
                                      ? SbdColors.borderDark
                                      : SbdColors.borderLight)),
                          width: (item.collected || item.notThere) ? 1.6 : 1,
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
                                      subtitle: 'Qty: ${item.qty}',
                                      headers: st.api.authImageHeaders,
                                    )
                                : null,
                            child: SbdSmartImage(
                              source: item.imageUrl,
                              width: 50,
                              height: 50,
                              borderRadius: BorderRadius.circular(10),
                              headers: st.api.authImageHeaders,
                              fallbackIcon: Icons.shopping_bag_outlined,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: () => st.togglePickupItem(item),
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
                                  const SizedBox(height: 2),
                                  Text(
                                    item.notThere
                                        ? 'Marked NOT THERE (Stylist alerted)'
                                        : 'Qty: ${item.qty} · ${item.collected ? 'Collected' : 'Tap when loaded'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: item.notThere
                                          ? SbdColors.crimson
                                          : (isDark
                                              ? SbdColors.mutedDark
                                              : SbdColors.mutedLight),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Not There',
                            onPressed: () => st.markPickupItemNotThere(item),
                            icon: Icon(
                              Icons.report_gmailerrorred_rounded,
                              size: 20,
                              color: item.notThere
                                  ? SbdColors.crimson
                                  : SbdColors.mutedLight,
                            ),
                          ),
                          Checkbox(
                            value: item.collected,
                            activeColor: SbdColors.emerald,
                            onChanged: (_) => st.togglePickupItem(item),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                if (!pk.arrived)
                  SbdBigButton(
                    label: 'I\'ve Arrived at Pickup',
                    icon: Icons.location_on_rounded,
                    onPressed: st.arriveAtPickup,
                  )
                else
                  SbdBigButton(
                    label: remaining > 0
                        ? 'Pickup Done ($remaining item left)'
                        : 'Pickup Complete — Next',
                    trailingIcon: Icons.arrow_forward_rounded,
                    tone: remaining > 0
                        ? BigButtonTone.gold
                        : BigButtonTone.emerald,
                    onPressed: () async {
                      if (pk.isFutureJob) {
                        final confirmed = await showModalBottomSheet<bool>(
                          context: context,
                          showDragHandle: true,
                          shape: const RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.vertical(top: Radius.circular(24)),
                          ),
                          builder: (ctx) => SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Pack at the BACK of the Truck',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'These keeps are for a future day\'s job${pk.jobInstallDate != null ? ' (${pk.jobInstallDate})' : ''}. Pack them at the back of the truck separate from today\'s items.',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: SbdColors.mutedLight,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  SbdBigButton(
                                    label: 'Packed at Back of Truck',
                                    icon: Icons.check_circle_rounded,
                                    tone: BigButtonTone.emerald,
                                    onPressed: () => Navigator.pop(ctx, true),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                        if (confirmed == true) {
                          await st.savePickupOvernightChoice(pk, 'packed_back');
                        }
                      }
                      await st.completePickup();
                    },
                  ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: () => _showSkipPickupDialog(context, st),
                    icon: const Icon(Icons.skip_next_rounded, size: 18),
                    label: const Text('Skip Pickup (Notify Dispatch)'),
                    style: TextButton.styleFrom(
                      foregroundColor: SbdColors.crimson,
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
