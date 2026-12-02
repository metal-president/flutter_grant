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

/// The iOS backend; the parameters replace device calls in tests.
PermissionBackend iosHomeKitPermissionBackend({
  void Function(IosCallback done)? readStatus,
  void Function(IosCallback done)? request,
}) => IosPermissionBackend(
  readStatus: () => iosCall(readStatus ?? ios.GrantHomeKitBridge.status),
  startRequest: request ?? ios.GrantHomeKitBridge.request,
  usageDescription: 'NSHomeKitUsageDescription',
  capability: 'HomeKit',
);
