import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Focus status permission. Reach it as `grant.focusStatus`.
///
/// iOS only: Android and the web report [PermissionStatus.unsupported].
final class FocusStatusPermission extends RequestablePermission {
  const FocusStatusPermission._() : super('focusStatus');

  @override
  PermissionBackend createBackend() => createFocusStatusPermissionBackend();
}

/// Adds [focusStatus] to [grant].
extension GrantFocusStatus on Grant {
  /// Focus status permission.
  FocusStatusPermission get focusStatus => const FocusStatusPermission._();
}
