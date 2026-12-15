import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/sbd_theme.dart';

/// Displays a local file image, network image (with optional auth headers),
/// or base64 data URI, with loading and error fallbacks.
class SbdSmartImage extends StatelessWidget {
  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Map<String, String>? headers;
  final IconData fallbackIcon;
  final Color? fallbackIconColor;

  const SbdSmartImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.headers,
    this.fallbackIcon = Icons.image_outlined,
    this.fallbackIconColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? SbdColors.canvasDark : SbdColors.canvasLight;
    final iconColor = fallbackIconColor ??
        (isDark ? SbdColors.mutedDark : SbdColors.mutedLight);

    Widget placeholder() => Container(
          width: width,
          height: height,
          color: bg,
          alignment: Alignment.center,
          child: Icon(fallbackIcon, color: iconColor, size: 22),
        );

    final src = source?.trim() ?? '';
    if (src.isEmpty) {
      return _wrapRadius(placeholder());
    }

    Widget img;
    if (src.startsWith('http://') || src.startsWith('https://')) {
      img = Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        headers: headers,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: bg,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else if (src.startsWith('data:image/')) {
      try {
        final idx = src.indexOf(',');
        final bytes = base64Decode(idx >= 0 ? src.substring(idx + 1) : src);
        img = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => placeholder(),
        );
      } catch (_) {
        img = placeholder();
      }
    } else {
      final file = File(src);
      img = Image.file(
        file,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    }

    return _wrapRadius(img);
  }

  Widget _wrapRadius(Widget child) {
    if (borderRadius == null) return child;
    return ClipRRect(borderRadius: borderRadius!, child: child);
  }
}

/// Full-screen pinch-to-zoom lightbox viewer for furniture, room, and proof photos.
void showFullScreenPhotoViewer(
  BuildContext context, {
  required String source,
  String? title,
  String? subtitle,
  Map<String, String>? headers,
}) {
  showDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.92),
    builder: (ctx) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null && title.isNotEmpty)
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              if (subtitle != null && subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
            ],
          ),
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.5,
            child: SbdSmartImage(
              source: source,
              fit: BoxFit.contain,
              headers: headers,
            ),
          ),
        ),
      );
    },
  );
}
