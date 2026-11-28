import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createMotionPermissionBackend() {
  if (Platform.isIOS) {
    return iosMotionPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidMotionPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosMotionPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantMotionBridge.status,
  startRequest: ios.GrantMotionBridge.request,
  usageDescription: 'NSMotionUsageDescription',
  readServiceStatus: () async =>
      iosServiceStatus(ios.GrantMotionBridge.serviceStatus()),
);

/// The Android backend.
PermissionBackend androidMotionPermissionBackend() => AndroidPermissionBackend(
  (v) => v.sdk >= 29
      ? const ['android.permission.ACTIVITY_RECOGNITION']
      : const [],
);
