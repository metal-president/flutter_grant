import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;

/// The backend for this platform.
PermissionBackend createNotificationPolicyPermissionBackend() {
  if (Platform.isAndroid) {
    return androidNotificationPolicyPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidNotificationPolicyPermissionBackend({
  bool Function()? granted,
}) => AndroidSettingsBackend(
  granted: granted ?? android.GrantNotificationPolicyBridge.granted,
  action: 'android.settings.NOTIFICATION_POLICY_ACCESS_SETTINGS',
  declaration: const ['android.permission.ACCESS_NOTIFICATION_POLICY'],
  withPackage: false,
);
