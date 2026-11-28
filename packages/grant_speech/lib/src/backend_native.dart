import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createSpeechPermissionBackend() {
  if (Platform.isIOS) {
    return iosSpeechPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosSpeechPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantSpeechBridge.status,
  startRequest: ios.GrantSpeechBridge.request,
  usageDescription: 'NSSpeechRecognitionUsageDescription',
  readServiceStatus: () async =>
      iosServiceStatus(ios.GrantSpeechBridge.serviceStatus()),
);
