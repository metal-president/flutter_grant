import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createAppTrackingPermissionBackend() {
  if (Platform.isIOS) {
    return iosAppTrackingPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosAppTrackingPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantAppTrackingBridge.status,
  startRequest: ios.GrantAppTrackingBridge.request,
  usageDescription: 'NSUserTrackingUsageDescription',
);
