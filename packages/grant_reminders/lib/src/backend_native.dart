import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createRemindersPermissionBackend() {
  if (Platform.isIOS) {
    return iosRemindersPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosRemindersPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantRemindersBridge.status,
  startRequest: ios.GrantRemindersBridge.request,
  usageDescription:
      'NSRemindersFullAccessUsageDescription (iOS 17 and later) and '
      'NSRemindersUsageDescription (earlier versions)',
);
