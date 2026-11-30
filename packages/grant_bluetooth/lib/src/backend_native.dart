import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;
import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createBluetoothPermissionBackend() {
  if (Platform.isIOS) {
    return iosBluetoothPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidBluetoothPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosBluetoothPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantBluetoothBridge.status,
  startRequest: ios.GrantBluetoothBridge.request,
  usageDescription: 'NSBluetoothAlwaysUsageDescription',
  readServiceStatus: () async =>
      iosServiceStatus(await iosCall(ios.GrantBluetoothBridge.serviceStatus)),
  changes: () => iosEvents(
    start: (engine, port, post) =>
        ios.GrantBluetoothBridge.startWatching(engine, port: port, post: post),
    stop: ios.GrantBluetoothBridge.stopWatching,
    stopEngine: ios.GrantBluetoothBridge.stopWatchingEngine,
  ),
);

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidBluetoothPermissionBackend({
  int Function()? serviceCode,
}) => AndroidBluetoothBackend(serviceCode: serviceCode);

/// Android: asks to turn Bluetooth on with the system dialog.
class AndroidBluetoothBackend extends AndroidPermissionBackend {
  /// Creates the backend; [serviceCode] replaces the device call in tests.
  AndroidBluetoothBackend({int Function()? serviceCode})
    : super(
        (v) => v.sdk >= 31
            ? const [
                'android.permission.BLUETOOTH_SCAN',
                'android.permission.BLUETOOTH_CONNECT',
                'android.permission.BLUETOOTH_ADVERTISE',
              ]
            : const [],
        serviceStatusOf: () => switch ((serviceCode ??
            android.GrantBluetoothBridge.serviceStatus)()) {
          0 => ServiceStatus.enabled,
          1 => ServiceStatus.disabled,
          2 => ServiceStatus.notAvailable,
          _ => ServiceStatus.unknown,
        },
        serviceBroadcast: 'android.bluetooth.adapter.action.STATE_CHANGED',
        serviceSettings: 'android.settings.BLUETOOTH_SETTINGS',
      );

  /// Shows the dialog that turns Bluetooth on. It needs BLUETOOTH_CONNECT on
  /// Android 12 and later; where the dialog cannot be shown, opens the
  /// Bluetooth settings instead.
  @override
  Future<ServiceStatus> requestServiceEnable(Permission permission) async {
    final current = await serviceStatus(permission);
    if (current != ServiceStatus.disabled) return current;
    try {
      await AndroidPermissions.startForResult(
        'android.bluetooth.adapter.action.REQUEST_ENABLE',
      );
    } on GrantException {
      await AndroidPermissions.openSettings(
        'android.settings.BLUETOOTH_SETTINGS',
        withPackage: false,
      );
    }
    return serviceStatus(permission);
  }
}
