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
}) => _AndroidNearbyWifiBackend(serviceCode: serviceCode);

const _fine = 'android.permission.ACCESS_FINE_LOCATION';
const _coarse = 'android.permission.ACCESS_COARSE_LOCATION';

final class _AndroidNearbyWifiBackend extends AndroidPermissionBackend {
  _AndroidNearbyWifiBackend({int Function()? serviceCode})
    : super(
        (v) => v.sdk >= 33
            ? const ['android.permission.NEARBY_WIFI_DEVICES']
            : v.sdk >= 31
            ? const [_fine, _coarse]
            : const [_fine],
        serviceStatusOf: () => switch ((serviceCode ??
            android.GrantNearbyWifiBridge.serviceStatus)()) {
          0 => ServiceStatus.enabled,
          1 => ServiceStatus.disabled,
          2 => ServiceStatus.notAvailable,
          _ => ServiceStatus.unknown,
        },
        serviceBroadcast: 'android.net.wifi.WIFI_STATE_CHANGED',
        serviceSettings: 'android.settings.WIFI_SETTINGS',
      );

  /// Before Android 13, Wi-Fi scans need precise location, so the app
  /// declares it. Android 12 and 12L ignore a request for precise location
  /// alone from apps that target Android 12 or later, so the request also
  /// asks for approximate location there, which Android adds to apps that
  /// declare precise location.
  @override
  List<String>? declaredPermissions() {
    if (AndroidPermissions.version.sdk < 33 &&
        !AndroidPermissions.declared.contains(_fine)) {
      throw GrantConfigurationException(
        'Add this permission to android/app/src/main/AndroidManifest.xml: '
        '<uses-permission android:name="$_fine" android:maxSdkVersion="32"/> '
        '(Wi-Fi scans need precise location)',
      );
    }
    return super.declaredPermissions();
  }
}
