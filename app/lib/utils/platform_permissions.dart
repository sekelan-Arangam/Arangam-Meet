import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Requests camera, microphone, and Bluetooth permissions safely across platforms.
/// On Web and Windows, permissions are prompted by the OS/browser on track creation.
class PlatformPermissions {
  static Future<bool> requestMediaPermissions({
    bool camera = true,
    bool microphone = true,
  }) async {
    if (kIsWeb) return true;

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final permissions = <Permission>[
          if (camera) Permission.camera,
          if (microphone) Permission.microphone,
          if (Platform.isAndroid) Permission.bluetoothConnect,
        ];
        final results = await permissions.request();
        final camOk = !camera || (results[Permission.camera]?.isGranted ?? false);
        final micOk =
            !microphone || (results[Permission.microphone]?.isGranted ?? false);
        return camOk && micOk;
      }
    } catch (_) {
      // Fallback gracefully if platform channel is unavailable
      return true;
    }
    return true;
  }

  static bool get supportsScreenShare {
    if (kIsWeb) return true;
    try {
      return Platform.isWindows || Platform.isMacOS || Platform.isLinux;
    } catch (_) {
      return false;
    }
  }

  static bool get isMobileNative {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }
}
