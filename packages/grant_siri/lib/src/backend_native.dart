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

/// The iOS backend; the parameters replace device calls in tests.
PermissionBackend iosSiriPermissionBackend({
  int Function()? readStatus,
  void Function(IosCallback done)? request,
}) => IosPermissionBackend(
  readStatus: readStatus ?? ios.GrantSiriBridge.status,
  startRequest: request ?? ios.GrantSiriBridge.request,
  usageDescription: 'NSSiriUsageDescription',
  capability: 'Siri',
);
