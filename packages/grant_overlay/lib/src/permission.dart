import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Display over other apps permission. Reach it as `grant.overlay`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class OverlayPermission extends SettingsPermission {
  const OverlayPermission._() : super('overlay');

  @override
  PermissionBackend createBackend() => createOverlayPermissionBackend();
}

/// Adds [overlay] to [grant].
extension GrantOverlay on Grant {
  /// Display over other apps permission.
  OverlayPermission get overlay => const OverlayPermission._();
}
