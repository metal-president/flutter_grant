import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createLocalNetworkPermissionBackend() {
  if (Platform.isIOS) {
    return iosLocalNetworkPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidLocalNetworkPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend; the parameters replace device calls in tests.
PermissionBackend iosLocalNetworkPermissionBackend({
  int Function()? readStatus,
  void Function(IosCallback done)? request,
}) => IosPermissionBackend(
  readStatus: readStatus ?? ios.GrantLocalNetworkBridge.status,
  startRequest: request ?? ios.GrantLocalNetworkBridge.request,
  usageDescription:
      'NSLocalNetworkUsageDescription and NSBonjourServices (with at '
      'least one service type, such as _myapp._tcp)',
  // The status is only known after asking, so always ask.
  canPrompt: (_) => true,
);

/// The Android backend.
PermissionBackend androidLocalNetworkPermissionBackend() =>
    AndroidPermissionBackend(
      (v) => v.sdk >= 37 && v.targetSdk >= 37
          ? const ['android.permission.ACCESS_LOCAL_NETWORK']
          : const [],
    );
