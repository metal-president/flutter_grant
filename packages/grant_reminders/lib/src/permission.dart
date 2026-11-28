import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Reminders permission. Reach it as `grant.reminders`.
///
/// iOS only: Android and the web report [PermissionStatus.unsupported].
final class RemindersPermission extends RequestablePermission {
  const RemindersPermission._() : super('reminders');

  @override
  PermissionBackend createBackend() => createRemindersPermissionBackend();
}

/// Adds [reminders] to [grant].
extension GrantReminders on Grant {
  /// Reminders permission.
  RemindersPermission get reminders => const RemindersPermission._();
}
