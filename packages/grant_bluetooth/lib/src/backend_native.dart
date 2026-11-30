import 'dart:async';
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
  Duration turnOnTimeout = const Duration(seconds: 5),
}) => AndroidBluetoothBackend(
  serviceCode: serviceCode,
  turnOnTimeout: turnOnTimeout,
);

const _stateChanged = 'android.bluetooth.adapter.action.STATE_CHANGED';

/// Android: asks to turn Bluetooth on with the system dialog.
class AndroidBluetoothBackend extends AndroidPermissionBackend {
  /// Creates the backend; [serviceCode] replaces the device call in tests.
  AndroidBluetoothBackend({
    int Function()? serviceCode,
    this.turnOnTimeout = const Duration(seconds: 5),
  }) : super(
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
         serviceBroadcast: _stateChanged,
         serviceSettings: 'android.settings.BLUETOOTH_SETTINGS',
       );

  /// Shows the dialog that turns Bluetooth on. It needs BLUETOOTH_CONNECT on
  /// Android 12 and later; where the dialog cannot be shown, opens the
  /// Bluetooth settings instead.
  @override
  Future<ServiceEnableResult> requestServiceEnable(
    Permission permission,
    Object? options,
  ) async {
    switch (await serviceStatus(permission)) {
      case ServiceStatus.enabled:
        return ServiceEnableResult.enabled;
      case ServiceStatus.notAvailable:
        return ServiceEnableResult.notAvailable;
      case ServiceStatus.disabled:
        break;
      case ServiceStatus.unknown || ServiceStatus.unsupported:
        // The adapter cannot be read now, so there is nothing to turn on.
        return ServiceEnableResult.notShown;
    }
    ServiceEnableResult fallback;
    try {
      final answered = await AndroidPermissions.startForResult(
        'android.bluetooth.adapter.action.REQUEST_ENABLE',
      );
      if (answered == true) {
        // Android reports OK when Bluetooth "has been turned on", which can
        // still be turning on: wait for it (up to turnOnTimeout), so that the
        // caller can usually use it right away. The answer is the user's
        // yes, so it stays enabled even if the wait runs out.
        await _waitUntilOn(permission);
        return ServiceEnableResult.enabled;
      }
      // Null: the activity went away during the dialog.
      fallback = answered == null
          ? ServiceEnableResult.notShown
          : ServiceEnableResult.declined;
    } on GrantException {
      fallback =
          await AndroidPermissions.openSettings(
            'android.settings.BLUETOOTH_SETTINGS',
            withPackage: false,
            fallBackToApp: false,
          )
          ? ServiceEnableResult.settingsOpened
          : ServiceEnableResult.notShown;
    }
    return await serviceStatus(permission) == ServiceStatus.enabled
        ? ServiceEnableResult.enabled
        : fallback;
  }

  /// How long [requestServiceEnable] waits for the adapter to be on after
  /// the user allowed it.
  final Duration turnOnTimeout;

  Future<void> _waitUntilOn(Permission permission) async {
    final on = Completer<void>();
    Future<void> check() async {
      if (!on.isCompleted &&
          await serviceStatus(permission) == ServiceStatus.enabled) {
        on.complete();
      }
    }

    // Listen first, so a change between the check and the listen is not
    // missed.
    final subscription = AndroidPermissions.broadcasts(_stateChanged)
        .listen((_) => check());
    await check();
    try {
      await on.future.timeout(turnOnTimeout, onTimeout: () {});
    } finally {
      await subscription.cancel();
    }
  }
}
