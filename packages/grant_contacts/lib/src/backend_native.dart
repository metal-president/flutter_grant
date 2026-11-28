import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createContactsPermissionBackend() {
  if (Platform.isIOS) {
    return iosContactsPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidContactsPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosContactsPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantContactsBridge.status,
  startRequest: ios.GrantContactsBridge.request,
  usageDescription: 'NSContactsUsageDescription',
);

/// The Android backend.
PermissionBackend androidContactsPermissionBackend() =>
    AndroidPermissionBackend(
      (_) => const [
        'android.permission.READ_CONTACTS',
        'android.permission.WRITE_CONTACTS',
      ],
    );
