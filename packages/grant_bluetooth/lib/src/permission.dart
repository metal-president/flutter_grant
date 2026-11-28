import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Bluetooth permission. Reach it as `grant.bluetooth`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class BluetoothPermission extends RequestablePermission
    with ServiceStatusPermission {
  const BluetoothPermission._() : super('bluetooth');

  @override
  PermissionBackend createBackend() => createBluetoothPermissionBackend();
}

/// Adds [bluetooth] to [grant].
extension GrantBluetooth on Grant {
  /// Bluetooth permission.
  BluetoothPermission get bluetooth => const BluetoothPermission._();
}
