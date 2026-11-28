import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createCameraPermissionBackend() {
  if (Platform.isIOS) {
    return iosCameraPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidCameraPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosCameraPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantCameraBridge.status,
  startRequest: ios.GrantCameraBridge.request,
  usageDescription: 'NSCameraUsageDescription',
);

/// The Android backend.
PermissionBackend androidCameraPermissionBackend() =>
    AndroidPermissionBackend((_) => const ['android.permission.CAMERA']);
