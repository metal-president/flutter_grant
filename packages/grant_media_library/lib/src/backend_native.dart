import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createMediaLibraryPermissionBackend() {
  if (Platform.isIOS) {
    return iosMediaLibraryPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidMediaLibraryPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosMediaLibraryPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantMediaLibraryBridge.status,
  startRequest: ios.GrantMediaLibraryBridge.request,
  usageDescription: 'NSAppleMusicUsageDescription',
);

/// The Android backend.
PermissionBackend androidMediaLibraryPermissionBackend() =>
    AndroidPermissionBackend(
      (v) => v.sdk >= 33
          ? const ['android.permission.READ_MEDIA_AUDIO']
          : const ['android.permission.READ_EXTERNAL_STORAGE'],
    );
