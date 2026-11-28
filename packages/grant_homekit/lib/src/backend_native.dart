import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createHomeKitPermissionBackend() {
  if (Platform.isIOS) {
    return iosHomeKitPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosHomeKitPermissionBackend() => IosPermissionBackend(
  readStatus: () => iosCall(ios.GrantHomeKitBridge.status),
  startRequest: ios.GrantHomeKitBridge.request,
  usageDescription: 'NSHomeKitUsageDescription',
  capability: 'HomeKit',
);
