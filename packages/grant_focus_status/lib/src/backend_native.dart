import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createFocusStatusPermissionBackend() {
  if (Platform.isIOS) {
    return iosFocusStatusPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosFocusStatusPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantFocusStatusBridge.status,
  startRequest: ios.GrantFocusStatusBridge.request,
  usageDescription: 'NSFocusStatusUsageDescription',
);
