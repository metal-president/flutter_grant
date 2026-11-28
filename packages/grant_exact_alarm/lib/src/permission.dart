import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Exact alarms permission. Reach it as `grant.exactAlarm`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class ExactAlarmPermission extends SettingsPermission {
  const ExactAlarmPermission._() : super('exactAlarm');

  @override
  PermissionBackend createBackend() => createExactAlarmPermissionBackend();
}

/// Adds [exactAlarm] to [grant].
extension GrantExactAlarm on Grant {
  /// Exact alarms permission.
  ExactAlarmPermission get exactAlarm => const ExactAlarmPermission._();
}
