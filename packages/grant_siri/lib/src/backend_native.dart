import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createSiriPermissionBackend() {
  if (Platform.isIOS) {
    return iosSiriPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosSiriPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantSiriBridge.status,
  startRequest: ios.GrantSiriBridge.request,
  usageDescription: 'NSSiriUsageDescription',
  capability: 'Siri',
);
