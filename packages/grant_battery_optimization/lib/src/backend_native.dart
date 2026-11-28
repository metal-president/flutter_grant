import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;
import 'permission.dart';

/// The backend for this platform.
PermissionBackend createBatteryOptimizationPermissionBackend() {
  if (Platform.isAndroid) {
    return androidBatteryOptimizationPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidBatteryOptimizationPermissionBackend({
  bool Function()? granted,
}) => AndroidBatteryBackend(granted: granted);

const _direct = 'android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS';

class AndroidBatteryBackend extends AndroidSettingsBackend {
  /// Creates the backend; [granted] replaces the device call in tests.
  AndroidBatteryBackend({bool Function()? granted})
    : super(
        granted: granted ?? android.GrantBatteryOptimizationBridge.granted,
        action: 'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
        declaration: const [],
        withPackage: false,
      );

  @override
  Future<PermissionStatus> openSettings(
    Permission permission,
    Object? options,
  ) async {
    if (options is! BatteryOptimizationDirect) {
      return super.openSettings(permission, options);
    }
    if (!AndroidPermissions.declared.contains(_direct)) {
      throw const GrantConfigurationException(
        'Add <uses-permission android:name="$_direct"/> to '
        'android/app/src/main/AndroidManifest.xml to use requestDirect(). '
        'Google Play allows it only for some kinds of apps.',
      );
    }
    if (await status(permission) == PermissionStatus.granted) {
      return PermissionStatus.granted;
    }
    await AndroidPermissions.openSettings(
      'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
    );
    return status(permission);
  }
}
