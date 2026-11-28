import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Motion and fitness (activity recognition) permission. Reach it as `grant.motion`.
///
/// Supported on iOS, Android and the web.
final class MotionPermission extends RequestablePermission
    with ServiceStatusPermission {
  const MotionPermission._() : super('motion');

  @override
  PermissionBackend createBackend() => createMotionPermissionBackend();
}

/// Adds [motion] to [grant].
extension GrantMotion on Grant {
  /// Motion and fitness (activity recognition) permission.
  MotionPermission get motion => const MotionPermission._();
}
