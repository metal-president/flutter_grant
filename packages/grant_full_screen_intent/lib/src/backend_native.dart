import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;

/// The backend for this platform.
PermissionBackend createFullScreenIntentPermissionBackend() {
  if (Platform.isAndroid) {
    return androidFullScreenIntentPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidFullScreenIntentPermissionBackend({
  bool Function()? granted,
}) => AndroidSettingsBackend(
  granted: () => AndroidPermissions.version.sdk >= 34
      ? (granted ?? android.GrantFullScreenIntentBridge.granted)()
      : null,
  action: 'android.settings.MANAGE_APP_USE_FULL_SCREEN_INTENT',
  declaration: const ['android.permission.USE_FULL_SCREEN_INTENT'],
);
