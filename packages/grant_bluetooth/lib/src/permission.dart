import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Bluetooth permission. Reach it as `grant.bluetooth`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class BluetoothPermission extends RequestablePermission
    with ServiceStatusPermission {
  const BluetoothPermission._() : super('bluetooth');

  /// Asks the user to turn Bluetooth on and completes with the outcome.
  ///
  /// Android shows the system dialog, or opens the Bluetooth settings where
  /// the dialog is not available ([ServiceEnableResult.settingsOpened] if
  /// Bluetooth is still off afterwards). When the user allows it, Android
  /// reports Bluetooth as turned on; the call waits up to 5 seconds for the
  /// adapter to finish turning on, then returns
  /// [ServiceEnableResult.enabled]. iOS and the web return
  /// [ServiceEnableResult.unsupported]: apps cannot ask there.
  ///
  /// A call made while another is in progress, such as after a double tap,
  /// does not ask again: it returns the same result.
  Future<ServiceEnableResult> requestServiceEnable() =>
      backend.requestServiceEnable(this, null);

  @override
  PermissionBackend createBackend() => createBluetoothPermissionBackend();
}

/// Adds [bluetooth] to [grant].
extension GrantBluetooth on Grant {
  /// Bluetooth permission.
  BluetoothPermission get bluetooth => const BluetoothPermission._();
}
