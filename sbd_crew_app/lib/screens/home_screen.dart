import 'package:flutter/material.dart';
import '../models/crew_models.dart';
import '../services/device_services.dart';
import '../state/crew_state.dart';
import '../theme/sbd_theme.dart';
import '../widgets/photo_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _showStartDayPhotoSheet(
      BuildContext context, CrewState st) async {
    PickedPhoto? capturedPhoto;
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final muted = isDark ? SbdColors.mutedDark : SbdColors.mutedLight;

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  22 + MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DAILY ATTENDANCE · PHOTO REQUIRED',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: SbdColors.gold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Start Day Check-In',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Take or upload a photo at 148 Sussex St, Pascoe Vale to verify your shift start.',
                      style: TextStyle(fontSize: 13, color: muted, height: 1.4),
                    ),
                    const SizedBox(height: 16),

                    SbdCheckRow(
                      title: 'Start Day Photo (Required)',
                      subtitle: capturedPhoto != null
                          ? 'Photo ready — tap to retake'
                          : 'Tap to take a photo or choose from gallery',
                      checked: capturedPhoto != null,
                      leadingIcon: Icons.camera_alt_outlined,
                      trailingIcon: Icons.camera_alt_rounded,
                      onTap: submitting
                          ? null
                          : () async {
                              final picked =
                                  await DeviceServices.captureOrPickPhoto(
                                ctx,
                                title: 'Start Day Photo',
                              );
                              if (picked != null) {
                                setModalState(() => capturedPhoto = picked);
                              }
                            },
                    ),

                    if (capturedPhoto != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SbdSmartImage(
                            source: capturedPhoto!.localPath,
                            width: double.infinity,
                            height: 185,
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 4),
                    SbdBigButton(
                      label: submitting
                          ? 'Uploading Photo & Starting...'
                          : 'Confirm & Start Day',
                      icon: Icons.play_circle_fill_rounded,
                      tone: capturedPhoto != null
                          ? BigButtonTone.emerald
                          : BigButtonTone.obsidian,
                      onPressed: (capturedPhoto != null && !submitting)
                          ? () async {
                              setModalState(() => submitting = true);
                              final photoToUpload = capturedPhoto!;
                              Navigator.pop(ctx);
                              await st.startShift(photo: photoToUpload);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Shift started — photo & GPS logged.',
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          : null,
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

  Future<void> _confirmEndDay(BuildContext context, CrewState st) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End Shift & Clock Out?'),
        content: Text(
          st.allStopsDone || st.stops.isEmpty
              ? 'Clock out for today? You can resume your shift later if needed.'
              : 'You still have unfinished stops (${st.completedJobsCount}/${st.stops.length} done). Are you sure you want to end your day now?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: SbdColors.crimson,
              foregroundColor: Colors.white,
            ),
            child: const Text('End Day'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await st.endShift();
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = CrewStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? SbdColors.mutedDark : SbdColors.mutedLight;
    final border = isDark ? SbdColors.borderDark : SbdColors.borderLight;
    final action = st.computeNextBigAction();
    final truckLabel = st.truckRego.isNotEmpty
        ? '${st.truckName} (${st.truckRego})'
        : st.truckName;
    final pickupSummary = st.pickups.isEmpty
        ? 'No pickups'
        : '${st.pickups.length} pickup${st.pickups.length == 1 ? '' : 's'}';

    return RefreshIndicator(
      color: SbdColors.gold,
      onRefresh: st.loadRunForActiveDate,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Always-Visible Shift Clocker (Today — works even when no truck run is assigned)
          if (!st.viewingTomorrow && st.shiftStart == null) ...[
            _ShiftClockerCard(
              isDark: isDark,
              accent: SbdColors.emerald,
              icon: Icons.camera_alt_rounded,
              eyebrow: 'DAILY ATTENDANCE · PHOTO REQUIRED',
              title: 'Start Day',
              subtitle:
                  'Upload a start-of-day photo at 148 Sussex St, Pascoe Vale to clock in.',
              buttonLabel: 'Start Day',
              buttonColor: SbdColors.emerald,
              onPressed: () => _showStartDayPhotoSheet(context, st),
            ),
            const SizedBox(height: 14),
          ] else if (!st.viewingTomorrow &&
              st.shiftStart != null &&
              st.shiftEnd == null) ...[
            _ShiftClockerCard(
              isDark: isDark,
              accent: SbdColors.cobalt,
              icon: Icons.access_time_filled_rounded,
              eyebrow: st.shiftGeofenceFlagged
                  ? 'SHIFT ACTIVE · AWAY FROM WAREHOUSE'
                  : 'SHIFT ACTIVE · CLOCKED IN',
              eyebrowColor: st.shiftGeofenceFlagged
                  ? SbdColors.gold
                  : SbdColors.emerald,
              title: 'Clocked in at ${st.shiftStart}',
              subtitle: st.shiftLocationStatus?.isNotEmpty == true
                  ? st.shiftLocationStatus!
                  : '148 Sussex St, Pascoe Vale',
              photoRef: st.shiftStartPhotoRef,
              photoHeaders: st.api.authImageHeaders,
              onPhotoTap: st.shiftStartPhotoRef != null &&
                      st.shiftStartPhotoRef!.isNotEmpty
                  ? () => showFullScreenPhotoViewer(
                        context,
                        source: st.shiftStartPhotoRef!,
                        title: 'Start Day Photo',
                        subtitle: 'Clocked in at ${st.shiftStart}',
                        headers: st.api.authImageHeaders,
                      )
                  : null,
              buttonLabel: 'End Day',
              buttonColor: SbdColors.crimson,
              onPressed: () => _confirmEndDay(context, st),
            ),
            const SizedBox(height: 14),
          ],

          // Executive Obsidian Active Shift Hero Card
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Date + Live Status Pill
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        st.activeDateHeader.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: SbdColors.goldBright,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (st.offlineMode
                                ? SbdColors.gold
                                : SbdColors.emeraldBright)
                            .withOpacity(0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: (st.offlineMode
                                  ? SbdColors.goldBright
                                  : SbdColors.emeraldBright)
                              .withOpacity(0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: st.offlineMode
                                  ? SbdColors.goldBright
                                  : SbdColors.emeraldBright,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            st.offlineMode ? 'OFFLINE' : 'LIVE CRM',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Middle Row: Truck Details + Progress Ring
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.12),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.local_shipping_outlined,
                                  size: 18,
                                  color: SbdColors.goldBright,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  truckLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${st.stops.length} job${st.stops.length == 1 ? '' : 's'} · $pickupSummary · ${st.crewNames}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withOpacity(0.72),
                              height: 1.35,
                            ),
                          ),
                          if (st.shiftStart != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 13,
                                  color: SbdColors.emeraldBright,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  st.shiftEnd != null
                                      ? 'Shift: ${st.shiftStart} – ${st.shiftEnd}'
                                      : 'Clocked in at ${st.shiftStart}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: SbdColors.emeraldBright,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    SbdProgressRing(
                      progress: st.progressPct,
                      size: 74,
                      color: st.shiftEnd != null || st.progressPct >= 1.0
                          ? SbdColors.emeraldBright
                          : SbdColors.goldBright,
                      trackColor: Colors.white.withOpacity(0.14),
                      textColor: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // THE ONE BIG BUTTON
                SbdBigButton(
                  label: st.isLoading ? 'Syncing Run...' : action.label,
                  trailingIcon:
                      st.isLoading ? null : Icons.arrow_forward_rounded,
                  tone: action.isGold
                      ? BigButtonTone.gold
                      : (action.isCobalt
                          ? BigButtonTone.cobalt
                          : BigButtonTone.emerald),
                  onPressed: st.isLoading ? null : action.onTap,
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    action.subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withOpacity(0.68),
                    ),
                  ),
                ),

                const SizedBox(height: 18),
                // Progress Bar + Task Counters
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      st.stops.isEmpty
                          ? 'No stops assigned'
                          : (st.allStopsDone
                              ? 'All ${st.stops.length} jobs complete'
                              : 'Job ${st.completedJobsCount + 1} of ${st.stops.length}'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${st.doneTasks} / ${st.totalTasks} tasks',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withOpacity(0.68),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: st.progressPct.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      st.allStopsDone
                          ? SbdColors.emeraldBright
                          : SbdColors.goldBright,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // RUN TOOLS Section Header + Sync CTA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'RUN TOOLS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: muted,
                ),
              ),
              TextButton.icon(
                onPressed: st.loadRunForActiveDate,
                icon: const Icon(Icons.sync_rounded, size: 15),
                label: const Text(
                  'Sync CRM',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: isDark ? SbdColors.goldBright : SbdColors.cobalt,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 2x2 Quick Action Tile Grid
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.view_carousel_outlined,
                  accent: SbdColors.cobalt,
                  title: 'Day Overview',
                  subtitle: '${st.stops.length} stops · ${st.pickups.length} pickups',
                  onTap: () => st.go(CrewScreen.dayOverview),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.local_shipping_outlined,
                  accent: SbdColors.emerald,
                  title: 'Check Truck',
                  subtitle: st.activeTruckContents.isNotEmpty
                      ? '${st.activeTruckContents.length} items on board'
                      : 'Verify cargo',
                  badgeText: st.activeTruckContents.isNotEmpty
                      ? '${st.activeTruckContents.length}'
                      : null,
                  onTap: () {
                    st.loadTruckContents();
                    st.go(CrewScreen.checkTruck);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.assignment_outlined,
                  accent: SbdColors.obsidianSoft,
                  title: 'Job Sheet',
                  subtitle: 'Full run manifest',
                  onTap: () => st.go(CrewScreen.jobSheet),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.event_outlined,
                  accent: SbdColors.gold,
                  title: st.viewingTomorrow ? 'Back to Today' : 'Tomorrow\'s Run',
                  subtitle: st.viewingTomorrow
                      ? 'Return to active run'
                      : 'Preview next day',
                  onTap: st.toggleTomorrow,
                ),
              ),
            ],
          ),

          // Shift Complete Celebration Card (Dark & Light contrast-safe + Resume Shift)
          if (st.shiftEnd != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark
                    ? SbdColors.emerald.withOpacity(0.16)
                    : SbdColors.emeraldSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: SbdColors.emerald.withOpacity(isDark ? 0.5 : 0.4),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: SbdColors.emeraldBright,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Great work today!',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? SbdColors.textDark
                                : SbdColors.emeraldDark,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: st.reopenShift,
                        icon: const Icon(Icons.replay_rounded, size: 15),
                        label: const Text('Resume'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? SbdColors.emeraldBright
                              : SbdColors.emeraldDark,
                          side: BorderSide(
                            color: SbdColors.emerald.withOpacity(0.45),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Jobs completed: ${st.completedJobsCount} of ${st.stops.length}\n'
                    'Tasks completed: ${st.doneTasks} of ${st.totalTasks}\n'
                    'Shift hours: ${st.shiftStart ?? '--'} to ${st.shiftEnd}',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: isDark
                          ? SbdColors.textDark.withOpacity(0.85)
                          : SbdColors.emeraldDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Reported Problems Dispatch Queue
          if (st.problems.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? SbdColors.surfaceDark : SbdColors.surfaceLight,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.sensors_rounded,
                        size: 16,
                        color: SbdColors.gold,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'DISPATCH ISSUE STATUS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...st.problems.take(4).map((p) {
                    final seen = p.status == 'Seen by Dispatch' ||
                        p.status == 'Resolved';
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          if (p.photoRef != null && p.photoRef!.isNotEmpty) ...[
                            GestureDetector(
                              onTap: () => showFullScreenPhotoViewer(
                                context,
                                source: p.photoRef!,
                                title: p.type,
                                subtitle: p.notes,
                                headers: st.api.authImageHeaders,
                              ),
                              child: SbdSmartImage(
                                source: p.photoRef,
                                width: 44,
                                height: 44,
                                borderRadius: BorderRadius.circular(10),
                                headers: st.api.authImageHeaders,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.type,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (p.notes.isNotEmpty)
                                  Text(
                                    p.notes,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: muted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SbdBadge(
                            text: p.status,
                            bg: seen
                                ? SbdColors.emeraldSoft
                                : SbdColors.goldSoft,
                            fg: seen
                                ? SbdColors.emeraldDark
                                : SbdColors.goldDark,
                            icon: seen
                                ? Icons.visibility_outlined
                                : Icons.schedule_rounded,
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShiftClockerCard extends StatelessWidget {
  final bool isDark;
  final Color accent;
  final IconData icon;
  final String eyebrow;
  final Color? eyebrowColor;
  final String title;
  final String subtitle;
  final String? photoRef;
  final Map<String, String>? photoHeaders;
  final VoidCallback? onPhotoTap;
  final String buttonLabel;
  final Color buttonColor;
  final VoidCallback onPressed;

  const _ShiftClockerCard({
    required this.isDark,
    required this.accent,
    required this.icon,
    required this.eyebrow,
    this.eyebrowColor,
    required this.title,
    required this.subtitle,
    this.photoRef,
    this.photoHeaders,
    this.onPhotoTap,
    required this.buttonLabel,
    required this.buttonColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? SbdColors.surfaceDark : SbdColors.surfaceLight;
    final muted = isDark ? SbdColors.mutedDark : SbdColors.mutedLight;
    final hasPhoto = photoRef != null && photoRef!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withOpacity(isDark ? 0.45 : 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(isDark ? 0.12 : 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          if (hasPhoto)
            GestureDetector(
              onTap: onPhotoTap,
              child: SbdSmartImage(
                source: photoRef,
                width: 44,
                height: 44,
                borderRadius: BorderRadius.circular(13),
                headers: photoHeaders,
              ),
            )
          else
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withOpacity(isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: isDark ? SbdColors.emeraldBright : accent,
                size: 24,
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: eyebrowColor ??
                        (isDark ? SbdColors.goldBright : accent),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: muted, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: buttonColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              buttonLabel,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String? badgeText;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? SbdColors.surfaceDark : SbdColors.surfaceLight;
    final border = isDark ? SbdColors.borderDark : SbdColors.borderLight;
    final muted = isDark ? SbdColors.mutedDark : SbdColors.mutedLight;
    final effectiveAccent =
        (accent == SbdColors.obsidianSoft && isDark) ? SbdColors.textDark : accent;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: effectiveAccent.withOpacity(isDark ? 0.16 : 0.1),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 19, color: effectiveAccent),
                  ),
                  if (badgeText != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: SbdColors.emerald.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? SbdColors.emeraldBright
                              : SbdColors.emeraldDark,
                        ),
                      ),
                    )
                  else
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 16,
                      color: muted.withOpacity(0.6),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
