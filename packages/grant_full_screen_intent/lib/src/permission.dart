import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Full-screen notifications (full-screen intents) permission. Reach it as `grant.fullScreenIntent`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class FullScreenIntentPermission extends SettingsPermission {
  const FullScreenIntentPermission._() : super('fullScreenIntent');

  @override
  PermissionBackend createBackend() =>
      createFullScreenIntentPermissionBackend();
}

/// Adds [fullScreenIntent] to [grant].
extension GrantFullScreenIntent on Grant {
  /// Full-screen notifications (full-screen intents) permission.
  FullScreenIntentPermission get fullScreenIntent =>
      const FullScreenIntentPermission._();
}
