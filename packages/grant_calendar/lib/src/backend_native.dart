import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createCalendarPermissionBackend() {
  if (Platform.isIOS) {
    return iosCalendarPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidCalendarPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend; the parameters replace device calls in tests.
PermissionBackend iosCalendarPermissionBackend({
  int Function()? readStatus,
  void Function(IosCallback done)? request,
}) => IosPermissionBackend(
  readStatus: readStatus ?? ios.GrantCalendarBridge.status,
  startRequest: request ?? ios.GrantCalendarBridge.request,
  usageDescription:
      'NSCalendarsFullAccessUsageDescription (iOS 17 and later) and '
      'NSCalendarsUsageDescription (earlier versions)',
  // Write-only access (limited) can still be raised to full access.
  canPrompt: (s) =>
      s == PermissionStatus.notDetermined || s == PermissionStatus.limited,
);

/// The Android backend.
PermissionBackend androidCalendarPermissionBackend() =>
    AndroidPermissionBackend(
      (_) => const [
        'android.permission.READ_CALENDAR',
        'android.permission.WRITE_CALENDAR',
      ],
    );

/// The backend for this platform.
PermissionBackend createCalendarWritePermissionBackend() {
  if (Platform.isIOS) {
    return iosCalendarWritePermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidCalendarWritePermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosCalendarWritePermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantCalendarBridge.statusWrite,
  startRequest: ios.GrantCalendarBridge.requestWrite,
  usageDescription:
      'NSCalendarsWriteOnlyAccessUsageDescription (iOS 17 and later) and '
      'NSCalendarsUsageDescription (earlier versions)',
);

/// The Android backend.
PermissionBackend androidCalendarWritePermissionBackend() =>
    AndroidPermissionBackend(
      (_) => const ['android.permission.WRITE_CALENDAR'],
    );
