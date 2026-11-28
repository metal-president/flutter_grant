import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

/// The backend for this platform.
PermissionBackend createSmsPermissionBackend() {
  if (Platform.isAndroid) {
    return androidSmsPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend.
PermissionBackend androidSmsPermissionBackend() => AndroidPermissionBackend(
  (_) => const [
    'android.permission.SEND_SMS',
    'android.permission.RECEIVE_SMS',
    'android.permission.READ_SMS',
    'android.permission.RECEIVE_WAP_PUSH',
    'android.permission.RECEIVE_MMS',
  ],
);
