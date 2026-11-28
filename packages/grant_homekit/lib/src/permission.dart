import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// HomeKit permission. Reach it as `grant.homeKit`.
///
/// iOS only: Android and the web report [PermissionStatus.unsupported].
final class HomeKitPermission extends RequestablePermission {
  const HomeKitPermission._() : super('homeKit');

  @override
  PermissionBackend createBackend() => createHomeKitPermissionBackend();
}

/// Adds [homeKit] to [grant].
extension GrantHomekit on Grant {
  /// HomeKit permission.
  HomeKitPermission get homeKit => const HomeKitPermission._();
}
