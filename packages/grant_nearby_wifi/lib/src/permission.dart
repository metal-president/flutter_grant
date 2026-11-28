import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Nearby Wi-Fi devices permission. Reach it as `grant.nearbyWifi`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class NearbyWifiPermission extends RequestablePermission
    with ServiceStatusPermission {
  const NearbyWifiPermission._() : super('nearbyWifi');

  @override
  PermissionBackend createBackend() => createNearbyWifiPermissionBackend();
}

/// Adds [nearbyWifi] to [grant].
extension GrantNearbyWifi on Grant {
  /// Nearby Wi-Fi devices permission.
  NearbyWifiPermission get nearbyWifi => const NearbyWifiPermission._();
}
