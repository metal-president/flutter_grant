import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:meta/meta.dart';

import 'backend.dart';

/// Notifications permission. Reach it as `grant.notifications`.
///
/// Supported on iOS, Android and the web.
final class NotificationsPermission extends RequestablePermission
    with SettingsScreenPermission {
  const NotificationsPermission._() : super('notifications');

  /// Asks for notification permission.
  ///
  /// On iOS, [provisional] asks for provisional authorization: no dialog is
  /// shown and notifications are delivered quietly to Notification Center;
  /// the status becomes [PermissionStatus.provisional]. A later request
  /// without [provisional] shows the normal dialog. [alert], [badge] and
  /// [sound] choose what notifications may do (iOS only).
  ///
  /// Android 13 and later show the dialog; earlier versions have no runtime
  /// permission, so the request returns the current state without a dialog.
  /// Android and the web ignore the options.
  @override
  Future<RequestResult> request({
    bool provisional = false,
    bool alert = true,
    bool badge = true,
    bool sound = true,
  }) => backend.request(
    this,
    NotificationRequestOptions(
      provisional: provisional,
      alert: alert,
      badge: badge,
      sound: sound,
    ),
  );

  /// Opens the app's notification settings (on iOS 16 and later; the app's
  /// page before that), waits until the user is back and returns the status
  /// then. The web returns the status.
  @override
  Future<PermissionStatus> openSettings() => backend.openSettings(this, null);

  @override
  PermissionBackend createBackend() => createNotificationsPermissionBackend();
}

/// Adds [notifications] to [grant].
extension GrantNotifications on Grant {
  /// Notifications permission.
  NotificationsPermission get notifications =>
      const NotificationsPermission._();
}

/// The options of a notification request, as passed to the backend (and
/// seen by `FakeGrant.onRequestWith`).
@immutable
final class NotificationRequestOptions {
  /// Creates options.
  const NotificationRequestOptions({
    this.provisional = false,
    this.alert = true,
    this.badge = true,
    this.sound = true,
  });

  /// Provisional authorization (iOS).
  final bool provisional;

  /// Alerts (iOS).
  final bool alert;

  /// Badges (iOS).
  final bool badge;

  /// Sounds (iOS).
  final bool sound;

  @override
  bool operator ==(Object other) =>
      other is NotificationRequestOptions &&
      other.provisional == provisional &&
      other.alert == alert &&
      other.badge == badge &&
      other.sound == sound;

  @override
  int get hashCode => Object.hash(provisional, alert, badge, sound);

  @override
  String toString() =>
      'NotificationRequestOptions(provisional: $provisional, alert: $alert, '
      'badge: $badge, sound: $sound)';
}
