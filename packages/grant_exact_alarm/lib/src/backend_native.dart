import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;

/// The backend for this platform.
PermissionBackend createExactAlarmPermissionBackend() {
  if (Platform.isAndroid) {
    return androidExactAlarmPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidExactAlarmPermissionBackend({
  bool Function()? granted,
}) => AndroidSettingsBackend(
  granted: () => AndroidPermissions.version.sdk >= 31
      ? (granted ?? android.GrantExactAlarmBridge.granted)()
      : null,
  action: 'android.settings.REQUEST_SCHEDULE_EXACT_ALARM',
  declaration: const [
    'android.permission.SCHEDULE_EXACT_ALARM',
    'android.permission.USE_EXACT_ALARM',
  ],
);
