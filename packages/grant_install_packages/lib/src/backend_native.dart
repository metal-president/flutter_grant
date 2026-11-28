import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;

/// The backend for this platform.
PermissionBackend createInstallPackagesPermissionBackend() {
  if (Platform.isAndroid) {
    return androidInstallPackagesPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidInstallPackagesPermissionBackend({
  bool Function()? granted,
}) => AndroidSettingsBackend(
  granted: () => AndroidPermissions.version.sdk >= 26
      ? (granted ?? android.GrantInstallPackagesBridge.granted)()
      : null,
  action: 'android.settings.MANAGE_UNKNOWN_APP_SOURCES',
  declaration: const ['android.permission.REQUEST_INSTALL_PACKAGES'],
);
