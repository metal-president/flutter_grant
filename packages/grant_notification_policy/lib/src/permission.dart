import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Do Not Disturb access (notification policy) permission. Reach it as `grant.notificationPolicy`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class NotificationPolicyPermission extends SettingsPermission {
  const NotificationPolicyPermission._() : super('notificationPolicy');

  @override
  PermissionBackend createBackend() =>
      createNotificationPolicyPermissionBackend();
}

/// Adds [notificationPolicy] to [grant].
extension GrantNotificationPolicy on Grant {
  /// Do Not Disturb access (notification policy) permission.
  NotificationPolicyPermission get notificationPolicy =>
      const NotificationPolicyPermission._();
}
