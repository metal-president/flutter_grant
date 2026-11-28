import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createMicrophonePermissionBackend() {
  if (Platform.isIOS) {
    return iosMicrophonePermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidMicrophonePermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosMicrophonePermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantMicrophoneBridge.status,
  startRequest: ios.GrantMicrophoneBridge.request,
  usageDescription: 'NSMicrophoneUsageDescription',
);

/// The Android backend.
PermissionBackend androidMicrophonePermissionBackend() =>
    AndroidPermissionBackend((_) => const ['android.permission.RECORD_AUDIO']);
