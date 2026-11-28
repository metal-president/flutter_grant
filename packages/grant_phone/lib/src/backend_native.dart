import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

/// The backend for this platform.
PermissionBackend createPhonePermissionBackend() {
  if (Platform.isAndroid) {
    return androidPhonePermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend.
PermissionBackend androidPhonePermissionBackend() => AndroidPermissionBackend(
  (v) => [
    'android.permission.READ_PHONE_STATE',
    'android.permission.CALL_PHONE',
    if (v.sdk >= 26) 'android.permission.READ_PHONE_NUMBERS',
    if (v.sdk >= 26) 'android.permission.ANSWER_PHONE_CALLS',
    'android.permission.READ_CALL_LOG',
    'android.permission.WRITE_CALL_LOG',
    'com.android.voicemail.permission.ADD_VOICEMAIL',
    'android.permission.USE_SIP',
  ],
);
