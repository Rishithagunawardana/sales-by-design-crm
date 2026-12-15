import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/sbd_theme.dart';

class BiometricAuthResult {
  final bool authenticated;
  final String message;
  final bool hardwareUnavailable;

  BiometricAuthResult({
    required this.authenticated,
    required this.message,
    this.hardwareUnavailable = false,
  });
}

class PickedPhoto {
  final String localPath;
  final String base64DataUrl;

  PickedPhoto({
    required this.localPath,
    required this.base64DataUrl,
  });
}

/// Native device integrations: Biometrics, Camera/Gallery, Phone Dialer, Maps, GPS.
class DeviceServices {
  static final LocalAuthentication _localAuth = LocalAuthentication();
  static final ImagePicker _picker = ImagePicker();

  /// Checks whether the device supports biometrics or device credentials.
  static Future<bool> isBiometricAvailable() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported || canCheck;
    } catch (_) {
      return false;
    }
  }

  /// Triggers the real Android BiometricPrompt / iOS Face ID / Touch ID / Device PIN dialog.
  static Future<BiometricAuthResult> authenticateBiometrics({
    String reason = 'Verify your identity to unlock SBD Crew',
  }) async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!supported && !canCheck) {
        return BiometricAuthResult(
          authenticated: false,
          hardwareUnavailable: true,
          message:
              'Biometric or screen-lock authentication is not set up on this device. Set a PIN or Fingerprint in Settings, or sign in with email & password.',
        );
      }

      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // Allows fingerprint/face OR device PIN/pattern
          useErrorDialogs: true,
        ),
      );

      if (didAuthenticate) {
        return BiometricAuthResult(
          authenticated: true,
          message: 'Biometric verification succeeded.',
        );
      }
      return BiometricAuthResult(
        authenticated: false,
        message: 'Biometric sign-in cancelled.',
      );
    } on PlatformException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('notenrolled') ||
          code.contains('passcodenotset') ||
          code.contains('notavailable')) {
        return BiometricAuthResult(
          authenticated: false,
          hardwareUnavailable: true,
          message:
              'No fingerprint, Face ID, or screen lock is enrolled on this device yet. Enable Fingerprint or PIN in Android Settings -> Security.',
        );
      }
      return BiometricAuthResult(
        authenticated: false,
        message: e.message ?? 'Biometric authentication failed (${e.code}).',
      );
    } catch (e) {
      return BiometricAuthResult(
        authenticated: false,
        message: 'Biometric check unavailable: $e',
      );
    }
  }

  /// Lets the crew member take a real photo with the camera or choose from gallery.
  static Future<PickedPhoto?> captureOrPickPhoto(
    BuildContext context, {
    String title = 'Capture Photo',
    ImageSource? directSource,
  }) async {
    ImageSource? source = directSource;
    if (source == null) {
      source = await showModalBottomSheet<ImageSource>(
        context: context,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: SbdColors.cobaltSoft,
                      child: Icon(Icons.camera_alt_rounded,
                          color: SbdColors.cobalt),
                    ),
                    title: const Text(
                      'Take Photo with Camera',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Use device camera'),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.camera),
                  ),
                  const SizedBox(height: 6),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: SbdColors.emeraldSoft,
                      child: Icon(Icons.photo_library_outlined,
                          color: SbdColors.emerald),
                    ),
                    title: const Text(
                      'Choose from Gallery',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Select an existing photo'),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    if (source == null) return null;

    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
      if (file == null) return null;

      final bytes = await File(file.path).readAsBytes();
      final ext = file.path.toLowerCase().endsWith('.png') ? 'png' : 'jpeg';
      final b64 = 'data:image/$ext;base64,${base64Encode(bytes)}';
      return PickedPhoto(localPath: file.path, base64DataUrl: b64);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open camera/gallery: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }
  }

  /// Launches native phone dialer.
  static Future<void> dialPhone(BuildContext context, String rawPhone) async {
    final clean = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No phone number available.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    final uri = Uri(scheme: 'tel', path: clean);
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Dial $rawPhone'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Dial $rawPhone'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// Launches Google Maps turn-by-turn navigation for an address.
  static Future<void> openNavigation(
    BuildContext context,
    String address,
  ) async {
    final encoded = Uri.encodeComponent(address);
    final googleMapsUri =
        Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$encoded');
    final geoUri = Uri.parse('geo:0,0?q=$encoded');
    try {
      if (await canLaunchUrl(googleMapsUri)) {
        await launchUrl(googleMapsUri, mode: LaunchMode.externalApplication);
        return;
      }
      if (await canLaunchUrl(geoUri)) {
        await launchUrl(geoUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Navigation destination: $address'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Gets current GPS position safely (never throws, times out cleanly after 4s).
  static Future<Position?> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 4),
        ),
      );
    } catch (_) {
      return null;
    }
  }
}
