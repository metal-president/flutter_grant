import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Calendar permission. Reach it as `grant.calendar`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class CalendarPermission extends RequestablePermission {
  const CalendarPermission._() : super('calendar');

  @override
  PermissionBackend createBackend() => createCalendarPermissionBackend();
}

/// Adds [calendar] to [grant].
extension GrantCalendar on Grant {
  /// Calendar permission.
  CalendarPermission get calendar => const CalendarPermission._();
}
