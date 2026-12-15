import 'package:flutter/material.dart';
import '../models/crew_models.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

/// SCREEN 13: MORE OPTIONS BOTTOM SHEET
void showMoreOptionsSheet(BuildContext context) {
  final st = CrewStateScope.of(context);
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final muted = isDark ? SbdColors.mutedDark : SbdColors.mutedLight;
      final border = isDark ? SbdColors.borderDark : SbdColors.borderLight;

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'APPEARANCE & TOOLS',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: SbdColors.gold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'More Options',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                  SbdBadge(
                    text: st.offlineMode ? 'OFFLINE' : 'LIVE API',
                    bg: st.offlineMode
                        ? SbdColors.goldSoft
                        : SbdColors.emeraldSoft,
                    fg: st.offlineMode
                        ? SbdColors.goldDark
                        : SbdColors.emeraldDark,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Portal: ${st.api.baseUrl}',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 16),

              // Visual Theme Switcher (Daylight Alabaster vs Midnight Obsidian)
              Text(
                'THEME',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: muted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ThemeOptionCard(
                      label: 'Daylight',
                      subtitle: 'Warm Alabaster',
                      selected: !st.darkMode,
                      previewCanvas: SbdColors.canvasLight,
                      previewSurface: SbdColors.surfaceLight,
                      previewAccent: SbdColors.obsidian,
                      previewGold: SbdColors.gold,
                      onTap: () {
                        if (st.darkMode) st.toggleTheme();
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ThemeOptionCard(
                      label: 'Midnight',
                      subtitle: 'Obsidian Atelier',
                      selected: st.darkMode,
                      previewCanvas: SbdColors.canvasDark,
                      previewSurface: SbdColors.surfaceElevatedDark,
                      previewAccent: SbdColors.goldBright,
                      previewGold: SbdColors.emeraldBright,
                      onTap: () {
                        if (!st.darkMode) st.toggleTheme();
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: border, height: 1),
              const SizedBox(height: 8),

              _SheetTile(
                icon: Icons.sync_rounded,
                accent: SbdColors.emerald,
                title: st.pendingSync.isNotEmpty
                    ? 'Sync ${st.pendingSync.length} Queued Updates'
                    : 'Refresh Runs from CRM',
                onTap: () {
                  Navigator.pop(ctx);
                  if (st.pendingSync.isNotEmpty) {
                    st.flushPendingSync();
                  } else {
                    st.loadRunForActiveDate();
                  }
                },
              ),
              _SheetTile(
                icon: Icons.local_shipping_outlined,
                accent: SbdColors.cobalt,
                title: st.activeTruckContents.isNotEmpty
                    ? 'Check the Truck (${st.activeTruckContents.length} on board)'
                    : 'Check the Truck',
                onTap: () {
                  Navigator.pop(ctx);
                  st.loadTruckContents();
                  st.go(CrewScreen.checkTruck);
                },
              ),
              _SheetTile(
                icon: Icons.assignment_outlined,
                accent: SbdColors.obsidianSoft,
                title: 'Read-Only Job Sheet',
                onTap: () {
                  Navigator.pop(ctx);
                  st.go(CrewScreen.jobSheet);
                },
              ),
              _SheetTile(
                icon: Icons.calendar_month_outlined,
                accent: SbdColors.gold,
                title: st.viewingTomorrow
                    ? 'Back to Today\'s Run'
                    : 'Tomorrow\'s Run (Read-Only)',
                onTap: () {
                  Navigator.pop(ctx);
                  st.toggleTomorrow();
                },
              ),
              _SheetTile(
                icon: Icons.verified_outlined,
                accent: SbdColors.gold,
                title: st.isTruckLeader
                    ? 'Step Down as Truck Leader'
                    : 'Take Over as Truck Leader',
                onTap: () {
                  Navigator.pop(ctx);
                  if (st.isTruckLeader) {
                    st.toggleTruckLeader();
                  } else {
                    _showLeaderTakeoverSheet(context, st);
                  }
                },
              ),
              _SheetTile(
                icon: Icons.cloud_off_outlined,
                accent: SbdColors.mutedLight,
                title: st.offlineMode
                    ? 'Go Back Online & Sync'
                    : 'Work Offline (Queue Changes)',
                onTap: () {
                  Navigator.pop(ctx);
                  st.toggleOffline();
                },
              ),
              _SheetTile(
                icon: Icons.flag_outlined,
                accent: SbdColors.emerald,
                title: 'Jump to End of Day',
                onTap: () {
                  Navigator.pop(ctx);
                  st.go(CrewScreen.endOfDay);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Divider(color: border, height: 1),
              ),
              _SheetTile(
                icon: Icons.logout_rounded,
                title: 'Sign Out',
                color: SbdColors.crimson,
                accent: SbdColors.crimson,
                onTap: () {
                  Navigator.pop(ctx);
                  st.signOut();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ThemeOptionCard extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool selected;
  final Color previewCanvas;
  final Color previewSurface;
  final Color previewAccent;
  final Color previewGold;
  final VoidCallback onTap;

  const _ThemeOptionCard({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.previewCanvas,
    required this.previewSurface,
    required this.previewAccent,
    required this.previewGold,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? SbdColors.borderDark : SbdColors.borderLight;
    final muted = isDark ? SbdColors.mutedDark : SbdColors.mutedLight;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? (isDark
                  ? SbdColors.gold.withOpacity(0.14)
                  : SbdColors.goldSoft.withOpacity(0.6))
              : (isDark ? SbdColors.surfaceElevatedDark : SbdColors.canvasLight),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? SbdColors.gold : border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mini UI preview swatch
            Container(
              height: 36,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: previewCanvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.black.withOpacity(0.08),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: previewAccent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 6,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: previewSurface,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 5,
                          width: 34,
                          decoration: BoxDecoration(
                            color: previewGold,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: SbdColors.gold,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color? color;
  final Color? accent;
  final VoidCallback onTap;

  const _SheetTile({
    required this.icon,
    required this.title,
    this.color,
    this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = color ??
        (accent == SbdColors.obsidianSoft && isDark
            ? SbdColors.textDark
            : accent) ??
        (isDark ? SbdColors.textDark : SbdColors.obsidian);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      dense: true,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconColor.withOpacity(isDark ? 0.16 : 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 19, color: iconColor),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 14.5,
          color: color,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: (isDark ? SbdColors.mutedDark : SbdColors.mutedLight)
            .withOpacity(0.7),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: onTap,
    );
  }
}

/// SCREEN 14A: REPORT AN ISSUE BOTTOM SHEET (Selectable Pill Tags + Real Photo)
void showReportProblemSheet(BuildContext context) {
  final st = CrewStateScope.of(context);
  final types = [
    'Tight fit',
    "Didn't fit",
    "Can't find it",
    'Damaged',
    "Can't get in at property",
    'Vehicle Issue',
    'Injury / Near Miss',
    'Finished Early',
  ];
  String selected = types.first;
  final notesCtrl = TextEditingController();
  PickedPhoto? attachedPhoto;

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
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: SbdColors.crimson),
                    SizedBox(width: 8),
                    Text(
                      'Report an Issue',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: SbdColors.crimson,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: types.map((t) {
                    final active = selected == t;
                    return ChoiceChip(
                      label: Text(t),
                      selected: active,
                      selectedColor: SbdColors.crimson,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : null,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                      onSelected: (_) => setModalState(() => selected = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Add a short note for Stylist & Dispatch...',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await DeviceServices.captureOrPickPhoto(
                      ctx,
                      title: 'Attach Issue Photo',
                    );
                    if (picked != null) {
                      setModalState(() => attachedPhoto = picked);
                    }
                  },
                  icon: Icon(
                    attachedPhoto != null
                        ? Icons.check_circle_rounded
                        : Icons.add_a_photo_outlined,
                    size: 18,
                    color: attachedPhoto != null ? SbdColors.emerald : null,
                  ),
                  label: Text(
                    attachedPhoto != null
                        ? 'Photo Attached (Tap to Retake)'
                        : 'Attach Photo (Optional)',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                if (attachedPhoto != null) ...[
                  const SizedBox(height: 10),
                  SbdSmartImage(
                    source: attachedPhoto!.localPath,
                    width: double.infinity,
                    height: 120,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ],
                const SizedBox(height: 14),
                SbdBigButton(
                  label: 'Send to Dispatch',
                  icon: Icons.send_rounded,
                  tone: BigButtonTone.crimson,
                  onPressed: () {
                    st.submitProblem(
                      selected,
                      notesCtrl.text.trim(),
                      photo: attachedPhoto,
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Issue sent to Dispatch.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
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

/// SCREEN 14B: PROPERTY DAMAGE LOG MODAL (Real Camera Capture + Backend Sync)
void showDamageLogModal(BuildContext context) {
  final st = CrewStateScope.of(context);
  final roomCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  String damageType = 'Pre-existing';
  PickedPhoto? capturedPhoto;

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
                const Text(
                  'Log Property Damage',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Pre-existing'),
                      selected: damageType == 'Pre-existing',
                      selectedColor: SbdColors.cobalt,
                      labelStyle: TextStyle(
                        color:
                            damageType == 'Pre-existing' ? Colors.white : null,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) =>
                          setModalState(() => damageType = 'Pre-existing'),
                    ),
                    ChoiceChip(
                      label: const Text('Caused during our job'),
                      selected: damageType == 'Caused during our job',
                      selectedColor: SbdColors.crimson,
                      labelStyle: TextStyle(
                        color: damageType == 'Caused during our job'
                            ? Colors.white
                            : null,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setModalState(
                          () => damageType = 'Caused during our job'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: roomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Area / Room *',
                    hintText: 'e.g. Hallway wall near entrance',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description *',
                    hintText: 'Describe the mark, scuff, or dent...',
                  ),
                ),
                const SizedBox(height: 12),
                SbdCheckRow(
                  title: 'Damage Photo (Required)',
                  subtitle: capturedPhoto != null
                      ? 'Photo captured — tap to retake'
                      : 'Tap to capture real photo',
                  checked: capturedPhoto != null,
                  leadingIcon: Icons.camera_alt_outlined,
                  trailingIcon: Icons.camera_alt_rounded,
                  onTap: () async {
                    final picked = await DeviceServices.captureOrPickPhoto(
                      ctx,
                      title: 'Capture Damage Photo',
                    );
                    if (picked != null) {
                      setModalState(() => capturedPhoto = picked);
                    }
                  },
                ),
                if (capturedPhoto != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SbdSmartImage(
                      source: capturedPhoto!.localPath,
                      width: double.infinity,
                      height: 140,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ],
                SbdBigButton(
                  label: 'Save Damage Log',
                  tone: damageType == 'Caused during our job'
                      ? BigButtonTone.crimson
                      : BigButtonTone.cobalt,
                  onPressed: capturedPhoto != null
                      ? () {
                          st.addDamageLog(
                            damageType: damageType,
                            room: roomCtrl.text.trim().isEmpty
                                ? 'General'
                                : roomCtrl.text.trim(),
                            desc: descCtrl.text.trim().isEmpty
                                ? 'Marked during walkthrough'
                                : descCtrl.text.trim(),
                            photo: capturedPhoto!,
                          );
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Property damage logged with photo.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      : null,
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// U18: 1-tap Backup / Crew Takeover as Truck Leader for today
void _showLeaderTakeoverSheet(BuildContext context, CrewState st) {
  const reasons = [
    'Not here',
    'Phone not working',
    'Swapped driver / role',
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
                'Take Over as Truck Leader',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Office will be notified that you are leading this truck for today.',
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
                    selectedColor: SbdColors.gold,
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
                label: 'Confirm Truck Leader Takeover',
                icon: Icons.verified_rounded,
                tone: BigButtonTone.gold,
                onPressed: () {
                  Navigator.pop(ctx);
                  st.toggleTruckLeader(reason: selected);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('You are now Truck Leader today — Office notified'),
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

