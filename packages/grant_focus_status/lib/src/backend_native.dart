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

/// The iOS backend; the parameters replace device calls in tests.
PermissionBackend iosFocusStatusPermissionBackend({
  int Function()? readStatus,
  void Function(IosCallback done)? request,
}) => IosPermissionBackend(
  readStatus: readStatus ?? ios.GrantFocusStatusBridge.status,
  startRequest: request ?? ios.GrantFocusStatusBridge.request,
  usageDescription: 'NSFocusStatusUsageDescription',
  capability: 'Communication Notifications',
);
