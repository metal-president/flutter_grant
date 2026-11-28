import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// App tracking (App Tracking Transparency) permission. Reach it as `grant.appTracking`.
///
/// iOS only: Android and the web report [PermissionStatus.unsupported].
final class AppTrackingPermission extends RequestablePermission {
  const AppTrackingPermission._() : super('appTracking');

  @override
  PermissionBackend createBackend() => createAppTrackingPermissionBackend();
}

/// Adds [appTracking] to [grant].
extension GrantAppTracking on Grant {
  /// App tracking (App Tracking Transparency) permission.
  AppTrackingPermission get appTracking => const AppTrackingPermission._();
}
