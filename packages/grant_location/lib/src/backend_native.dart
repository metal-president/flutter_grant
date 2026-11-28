import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;
import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createLocationPermissionBackend() {
  if (Platform.isIOS) {
    return iosLocationPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidLocationPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosLocationPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantLocationBridge.status,
  startRequest: ios.GrantLocationBridge.request,
  usageDescription: 'NSLocationWhenInUseUsageDescription',
  readServiceStatus: () async =>
      iosServiceStatus(await iosCall(ios.GrantLocationBridge.serviceStatus)),
);

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidLocationPermissionBackend({
  ServiceStatus Function()? serviceStatusOf,
}) => AndroidLocationBackend(serviceStatusOf: serviceStatusOf);

const _fine = 'android.permission.ACCESS_FINE_LOCATION';
const _coarse = 'android.permission.ACCESS_COARSE_LOCATION';

/// Approximate location only (when the app also asks for precise location)
/// is reported as limited.
class AndroidLocationBackend extends AndroidPermissionBackend {
  /// Creates the backend; [serviceStatusOf] replaces the device call in tests.
  AndroidLocationBackend({ServiceStatus Function()? serviceStatusOf})
    : super(
        (_) => const [_fine, _coarse],
        serviceStatusOf:
            serviceStatusOf ??
            () => android.GrantLocationBridge.serviceEnabled()
                ? ServiceStatus.enabled
                : ServiceStatus.disabled,
      );

  @override
  PermissionStatus evaluate(Map<String, AndroidPermissionState> states) {
    if (states[_fine] == AndroidPermissionState.granted) {
      return PermissionStatus.granted;
    }
    if (states.containsKey(_fine) &&
        states[_coarse] == AndroidPermissionState.granted) {
      return PermissionStatus.limited;
    }
    return super.evaluate(states);
  }
}
