import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;

/// The backend for this platform.
PermissionBackend createOverlayPermissionBackend() {
  if (Platform.isAndroid) {
    return androidOverlayPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidOverlayPermissionBackend({bool Function()? granted}) =>
    AndroidSettingsBackend(
      granted: granted ?? android.GrantOverlayBridge.granted,
      action: 'android.settings.action.MANAGE_OVERLAY_PERMISSION',
      declaration: const ['android.permission.SYSTEM_ALERT_WINDOW'],
    );
