import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;

/// The backend for this platform.
PermissionBackend createNearbyWifiPermissionBackend() {
  if (Platform.isAndroid) {
    return androidNearbyWifiPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidNearbyWifiPermissionBackend({
  int Function()? serviceCode,
}) => AndroidPermissionBackend(
  (v) => v.sdk >= 33
      ? const ['android.permission.NEARBY_WIFI_DEVICES']
      // Android 12 and 12L ignore a request for precise location alone from
      // apps that target Android 12 or later.
      : v.sdk >= 31
      ? const [
          'android.permission.ACCESS_FINE_LOCATION',
          'android.permission.ACCESS_COARSE_LOCATION',
        ]
      : const ['android.permission.ACCESS_FINE_LOCATION'],
  serviceStatusOf: () =>
      switch ((serviceCode ?? android.GrantNearbyWifiBridge.serviceStatus)()) {
        0 => ServiceStatus.enabled,
        1 => ServiceStatus.disabled,
        2 => ServiceStatus.notAvailable,
        _ => ServiceStatus.unknown,
      },
  serviceBroadcast: 'android.net.wifi.WIFI_STATE_CHANGED',
  serviceSettings: 'android.settings.WIFI_SETTINGS',
);
