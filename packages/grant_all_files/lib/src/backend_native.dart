import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;

/// The backend for this platform.
PermissionBackend createAllFilesPermissionBackend() {
  if (Platform.isAndroid) {
    return androidAllFilesPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidAllFilesPermissionBackend({
  bool Function()? granted,
}) => AndroidPermissions.version.sdk >= 30
    ? AndroidSettingsBackend(
        granted: granted ?? android.GrantAllFilesBridge.granted,
        action: 'android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION',
        declaration: const ['android.permission.MANAGE_EXTERNAL_STORAGE'],
      )
    : LegacyStorageBackend();

/// Before Android 11, broad file access is the storage runtime permission,
/// so openSettings shows its dialog.
class LegacyStorageBackend extends PermissionBackend {
  final _storage = AndroidPermissionBackend(
    (_) => const [
      'android.permission.READ_EXTERNAL_STORAGE',
      'android.permission.WRITE_EXTERNAL_STORAGE',
    ],
  );

  @override
  Future<PermissionStatus> status(Permission permission) =>
      _storage.status(permission);

  @override
  Future<PermissionStatus> openSettings(
    Permission permission,
    Object? options,
  ) async => (await _storage.request(permission, options)).status;
}
