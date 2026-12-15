import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Architectural Luxury Design System for Sales by Design Homes (SBD Crew)
/// Warm Alabaster Daylight + Midnight Obsidian Night themes
class SbdColors {
  // Light Mode (Architectural Warm Alabaster — sunlight readable, zero glare)
  static const canvasLight = Color(0xFFF5F3EE);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceSubtleLight = Color(0xFFFAF8F5);
  static const borderLight = Color(0xFFE6E1D8);
  static const obsidian = Color(0xFF12151C);
  static const obsidianSoft = Color(0xFF1E2430);
  static const mutedLight = Color(0xFF666B78);

  // Dark Mode (Midnight Atelier — deep cab-friendly contrast)
  static const canvasDark = Color(0xFF0B0E14);
  static const surfaceDark = Color(0xFF141923);
  static const surfaceElevatedDark = Color(0xFF1B2230);
  static const borderDark = Color(0xFF252D3D);
  static const textDark = Color(0xFFF4F6F9);
  static const mutedDark = Color(0xFF949DAD);

  // Signature Refined Accents
  // Architectural Forest Emerald (Success / Primary Action)
  static const emerald = Color(0xFF0F766E);
  static const emeraldBright = Color(0xFF149187);
  static const emeraldSoft = Color(0xFFE7F5F3);
  static const emeraldDark = Color(0xFF0B4F4A);

  // Executive Deep Navy-Steel (Info / Navigation / Active)
  static const cobalt = Color(0xFF1E3A5F);
  static const cobaltBright = Color(0xFF2D5588);
  static const cobaltDark = Color(0xFF142842);
  static const cobaltSoft = Color(0xFFEDF3FA);

  // Brushed Champagne Bronze (Luxury Brand Highlight / Warnings)
  static const gold = Color(0xFFB47B2B);
  static const goldBright = Color(0xFFC9913F);
  static const goldSoft = Color(0xFFFAF2E3);
  static const goldDark = Color(0xFF7A5016);

  // Editorial Terracotta Crimson (Urgent / Damage / Issue)
  static const crimson = Color(0xFFC23535);
  static const crimsonBright = Color(0xFFD94848);
  static const crimsonSoft = Color(0xFFFCEDED);
  static const crimsonDark = Color(0xFF881D1D);

  // Deep Atelier Plum (Pickups / Third-Party Suppliers)
  static const purple = Color(0xFF6D3B9E);
  static const purpleSoft = Color(0xFFF3ECFA);
}

class SbdTheme {
  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: SbdColors.cobalt,
      onPrimary: Colors.white,
      secondary: SbdColors.emerald,
      onSecondary: Colors.white,
      tertiary: SbdColors.gold,
      error: SbdColors.crimson,
      onError: Colors.white,
      surface: SbdColors.surfaceLight,
      onSurface: SbdColors.obsidian,
      outline: SbdColors.borderLight,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: SbdColors.canvasLight,
      colorScheme: scheme,
      dividerColor: SbdColors.borderLight,
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: SbdColors.obsidian,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: SbdColors.obsidian,
        ),
        titleMedium: TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
          color: SbdColors.obsidian,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: SbdColors.obsidian,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          color: SbdColors.mutedLight,
        ),
      ),
      cardTheme: CardThemeData(
        color: SbdColors.surfaceLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: SbdColors.obsidian.withOpacity(0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SbdColors.borderLight, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SbdColors.obsidian,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SbdColors.cobalt,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SbdColors.obsidian,
          side: const BorderSide(color: SbdColors.borderLight, width: 1.3),
          backgroundColor: SbdColors.surfaceLight,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SbdColors.surfaceLight,
        selectedColor: SbdColors.obsidian,
        disabledColor: SbdColors.canvasLight,
        side: const BorderSide(color: SbdColors.borderLight),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: SbdColors.obsidian,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SbdColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: Color(0xFFCFC8BC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SbdColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: SbdColors.obsidian,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: const DividerThemeData(
        color: SbdColors.borderLight,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SbdColors.surfaceSubtleLight,
        hintStyle: const TextStyle(color: SbdColors.mutedLight, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SbdColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SbdColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SbdColors.cobalt, width: 1.8),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: Color(0xFF5B9BD5),
      onPrimary: Color(0xFF08101C),
      secondary: Color(0xFF1EA896),
      onSecondary: Color(0xFF061A17),
      tertiary: SbdColors.goldBright,
      error: Color(0xFFE05A5A),
      onError: Colors.white,
      surface: SbdColors.surfaceDark,
      onSurface: SbdColors.textDark,
      outline: SbdColors.borderDark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: SbdColors.canvasDark,
      colorScheme: scheme,
      dividerColor: SbdColors.borderDark,
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: SbdColors.textDark,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: SbdColors.textDark,
        ),
        titleMedium: TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
          color: SbdColors.textDark,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: SbdColors.textDark,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          color: SbdColors.mutedDark,
        ),
      ),
      cardTheme: CardThemeData(
        color: SbdColors.surfaceDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: SbdColors.borderDark, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SbdColors.cobaltBright,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF2D5588),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SbdColors.textDark,
          side: const BorderSide(color: SbdColors.borderDark, width: 1.3),
          backgroundColor: SbdColors.surfaceElevatedDark,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SbdColors.surfaceElevatedDark,
        selectedColor: SbdColors.cobaltBright,
        disabledColor: SbdColors.canvasDark,
        side: const BorderSide(color: SbdColors.borderDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: SbdColors.textDark,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SbdColors.surfaceDark,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: SbdColors.borderDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SbdColors.surfaceDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: SbdColors.surfaceElevatedDark,
        contentTextStyle: const TextStyle(
          color: SbdColors.textDark,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: SbdColors.borderDark),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: SbdColors.borderDark,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SbdColors.canvasDark,
        hintStyle: const TextStyle(color: SbdColors.mutedDark, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SbdColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SbdColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF5B9BD5), width: 1.8),
        ),
      ),
    );
  }
}

enum BigButtonTone { emerald, cobalt, gold, obsidian, crimson }

/// Signature 60dp Executive "One Big Button" with subtle luxury gradient & haptic feedback
class SbdBigButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final BigButtonTone tone;
  final VoidCallback? onPressed;

  const SbdBigButton({
    super.key,
    required this.label,
    this.icon,
    this.trailingIcon,
    this.tone = BigButtonTone.emerald,
    this.onPressed,
  });

  List<Color> get _gradient {
    switch (tone) {
      case BigButtonTone.emerald:
        return const [SbdColors.emeraldBright, SbdColors.emerald];
      case BigButtonTone.cobalt:
        return const [SbdColors.cobaltBright, SbdColors.cobalt];
      case BigButtonTone.gold:
        return const [SbdColors.goldBright, SbdColors.gold];
      case BigButtonTone.obsidian:
        return const [SbdColors.obsidianSoft, SbdColors.obsidian];
      case BigButtonTone.crimson:
        return const [SbdColors.crimsonBright, SbdColors.crimson];
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final colors = _gradient;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        gradient: enabled
            ? LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: enabled
            ? null
            : (isDark ? SbdColors.surfaceElevatedDark : const Color(0xFFE5E1D9)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: enabled
              ? Colors.white.withOpacity(0.14)
              : (isDark ? SbdColors.borderDark : SbdColors.borderLight),
          width: 1,
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: colors.last.withOpacity(isDark ? 0.35 : 0.26),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticFeedback.mediumImpact();
                  onPressed!();
                }
              : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 21,
                    color: enabled
                        ? Colors.white
                        : (isDark ? SbdColors.mutedDark : SbdColors.mutedLight),
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: enabled
                          ? Colors.white
                          : (isDark
                              ? SbdColors.mutedDark
                              : SbdColors.mutedLight),
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(
                    trailingIcon,
                    size: 19,
                    color: enabled
                        ? Colors.white.withOpacity(0.92)
                        : (isDark ? SbdColors.mutedDark : SbdColors.mutedLight),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Executive Circular Progress Ring used on Home & End-of-Day screens
class SbdProgressRing extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final double size;
  final Color color;
  final Color? textColor;
  final Color? trackColor;

  const SbdProgressRing({
    super.key,
    required this.progress,
    this.size = 76,
    this.color = SbdColors.emerald,
    this.textColor,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (progress.clamp(0.0, 1.0) * 100).round();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              activeColor: color,
              trackColor: trackColor ??
                  (isDark ? SbdColors.borderDark : SbdColors.borderLight),
            ),
          ),
          Text(
            '$pct%',
            style: TextStyle(
              fontSize: size * 0.24,
              fontWeight: FontWeight.w800,
              color: textColor ?? (isDark ? Colors.white : SbdColors.obsidian),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  _RingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
      old.activeColor != activeColor ||
      old.trackColor != trackColor;
}

/// Refined high-contrast 64dp tappable checklist row with icon medallion
class SbdCheckRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool checked;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  const SbdCheckRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.checked,
    this.leadingIcon,
    this.trailingIcon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = checked
        ? (isDark
            ? SbdColors.emeraldDark.withOpacity(0.28)
            : SbdColors.emeraldSoft.withOpacity(0.65))
        : (isDark ? SbdColors.surfaceDark : SbdColors.surfaceLight);
    final border = checked
        ? SbdColors.emerald.withOpacity(isDark ? 0.7 : 0.55)
        : (isDark ? SbdColors.borderDark : SbdColors.borderLight);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border, width: checked ? 1.5 : 1.0),
              boxShadow: (!isDark && !checked)
                  ? [
                      BoxShadow(
                        color: SbdColors.obsidian.withOpacity(0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                if (leadingIcon != null) ...[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: checked
                          ? SbdColors.emerald.withOpacity(isDark ? 0.28 : 0.14)
                          : (isDark
                              ? SbdColors.surfaceElevatedDark
                              : SbdColors.canvasLight),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      leadingIcon,
                      size: 19,
                      color: checked
                          ? (isDark
                              ? const Color(0xFF5EEAD4)
                              : SbdColors.emerald)
                          : (isDark
                              ? SbdColors.mutedDark
                              : SbdColors.cobalt),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.15,
                          color: checked
                              ? (isDark ? Colors.white : SbdColors.emeraldDark)
                              : (isDark ? SbdColors.textDark : SbdColors.obsidian),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: checked
                              ? (isDark
                                  ? const Color(0xFF99F6E4)
                                  : SbdColors.emeraldDark.withOpacity(0.85))
                              : (isDark
                                  ? SbdColors.mutedDark
                                  : SbdColors.mutedLight),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: checked ? SbdColors.emerald : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: checked
                          ? SbdColors.emerald
                          : (isDark
                              ? SbdColors.borderDark
                              : const Color(0xFFC5BFB3)),
                      width: 1.8,
                    ),
                  ),
                  child: Icon(
                    checked
                        ? Icons.check_rounded
                        : (trailingIcon ?? Icons.circle_outlined),
                    size: checked ? 18 : 16,
                    color: checked
                        ? Colors.white
                        : (trailingIcon != null
                            ? (isDark
                                ? const Color(0xFF5B9BD5)
                                : SbdColors.cobalt)
                            : Colors.transparent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Refined editorial status pill badge
class SbdBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final IconData? icon;

  const SbdBadge({
    super.key,
    required this.text,
    required this.bg,
    required this.fg,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withOpacity(0.16), width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.25,
            ),
          ),
        ],
      ),
    );
  }
}
