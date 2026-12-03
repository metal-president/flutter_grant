import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Calendar permission. Reach it as `grant.calendar`.
///
/// Full access to calendar events. On iOS 17 and later,
/// [PermissionStatus.limited] means write-only access: the app can add
/// events but not read them, and [ensure] asks to raise it to full access.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class CalendarPermission extends RequestablePermission {
  const CalendarPermission._() : super('calendar');

  @override
  PermissionBackend createBackend() => createCalendarPermissionBackend();

  @override
  bool get raisesLimited => true;
}

/// Adds [calendar] to [grant].
extension GrantCalendar on Grant {
  /// Calendar permission.
  CalendarPermission get calendar => const CalendarPermission._();
}

/// Write-only calendar permission. Reach it as `grant.calendarWrite`.
///
/// Adding events without reading the calendar (iOS 17 and later; calendar access on earlier iOS). Apps that only add events should use this instead of `grant.calendar`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class CalendarWritePermission extends RequestablePermission {
  const CalendarWritePermission._() : super('calendarWrite');

  @override
  PermissionBackend createBackend() => createCalendarWritePermissionBackend();
}

/// Adds [calendarWrite] to [grant].
extension GrantCalendarWrite on Grant {
  /// Write-only calendar permission.
  CalendarWritePermission get calendarWrite =>
      const CalendarWritePermission._();
}
