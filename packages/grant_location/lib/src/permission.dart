import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Location permission. Reach it as `grant.location`.
///
/// Supported on iOS, Android and the web.
final class LocationPermission extends RequestablePermission
    with ServiceStatusPermission {
  const LocationPermission._() : super('location');

  @override
  PermissionBackend createBackend() => createLocationPermissionBackend();
}

/// Adds [location] to [grant].
extension GrantLocation on Grant {
  /// Location permission.
  LocationPermission get location => const LocationPermission._();
}
