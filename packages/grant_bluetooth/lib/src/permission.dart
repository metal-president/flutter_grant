import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Bluetooth permission. Reach it as `grant.bluetooth`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class BluetoothPermission extends RequestablePermission
    with ServiceStatusPermission {
  const BluetoothPermission._() : super('bluetooth');

  /// Asks the user to turn Bluetooth on (Android: the system dialog, or the
  /// Bluetooth settings where the dialog is not available) and returns the
  /// service status afterwards. iOS and the web return
  /// [ServiceStatus.unsupported]: apps cannot ask there.
  Future<ServiceStatus> requestServiceEnable() =>
      backend.requestServiceEnable(this);

  @override
  PermissionBackend createBackend() => createBluetoothPermissionBackend();
}

/// Adds [bluetooth] to [grant].
extension GrantBluetooth on Grant {
  /// Bluetooth permission.
  BluetoothPermission get bluetooth => const BluetoothPermission._();
}
