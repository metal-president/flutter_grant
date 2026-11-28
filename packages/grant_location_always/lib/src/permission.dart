import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Location at all times (background location) permission. Reach it as `grant.locationAlways`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class LocationAlwaysPermission extends RequestablePermission
    with ServiceStatusPermission {
  const LocationAlwaysPermission._() : super('locationAlways');

  @override
  PermissionBackend createBackend() => createLocationAlwaysPermissionBackend();
}

/// Adds [locationAlways] to [grant].
extension GrantLocationAlways on Grant {
  /// Location at all times (background location) permission.
  LocationAlwaysPermission get locationAlways =>
      const LocationAlwaysPermission._();
}
