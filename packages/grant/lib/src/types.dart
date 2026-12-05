import 'package:meta/meta.dart';

/// The state of a permission.
enum PermissionStatus {
  /// The app has not asked yet, so [Permission]'s `request` can show the
  /// system dialog.
  notDetermined,

  /// The user allowed it.
  granted,

  /// The user declined it, or it was turned off in the system settings.
  denied,

  /// The app cannot get it, for example because of parental controls or a
  /// device management profile. The user cannot change it either.
  restricted,

  /// Allowed in part: some photos or contacts only, approximate location
  /// only, or write-only calendar access.
  limited,

  /// Allowed provisionally: iOS delivers notifications quietly to
  /// Notification Center only.
  provisional,

  /// The permission does not exist on this platform or OS version.
  unsupported;

  /// Whether the app can use the feature now, at least in part: true for
  /// [granted], [limited] and [provisional].
  bool get isUsable =>
      this == granted || this == limited || this == provisional;
}

/// Whether `request` showed a system dialog.
enum PromptDialog {
  /// A dialog (or a settings screen opened by the system) was shown.
  shown,

  /// Nothing was shown: the permission was already decided, or Android
  /// no longer shows the dialog after the user declined it.
  notShown,

  /// Not known: the web does not tell, and neither does iOS in some cases,
  /// such as iOS 27 when it asks about location at all times from "while in
  /// use".
  unknown,
}

/// Why `ensure` asks the app to explain a permission before requesting it.
enum ExplainReason {
  /// The app has not asked yet ([PermissionStatus.notDetermined]): the
  /// request that comes next can show the system dialog for the first time.
  firstTime,

  /// The user declined before, and Android suggests explaining why the app
  /// needs the permission before asking again (see `shouldShowRationale`).
  afterDenial,
}

/// The result of a permission request.
@immutable
final class RequestResult {
  /// Creates a result.
  const RequestResult(this.status, {this.dialog = PromptDialog.unknown});

  /// The state after the request.
  final PermissionStatus status;

  /// Whether a dialog was shown.
  ///
  /// [PermissionStatus.denied] with [PromptDialog.notShown] means the system
  /// did not ask the user, so only the settings can change it: see
  /// [needsSettings].
  ///
  /// Android does not report whether it showed the dialog, so the packages
  /// watch the request there. Android 17 and later tell exactly when a
  /// permission stays denied; on earlier versions, a user who answers within
  /// half a second can get [PromptDialog.notShown]. Decide on offering the
  /// settings with [needsSettings] (or `ensure`), and handle
  /// [PromptDialog.unknown] when reading this.
  final PromptDialog dialog;

  /// Whether the app can use the feature now, at least in part: the same as
  /// [PermissionStatus.isUsable] of [status].
  bool get isUsable => status.isUsable;

  /// Whether only the settings can change the permission now: the status is
  /// [PermissionStatus.denied] and the system showed no dialog
  /// ([PromptDialog.notShown]).
  ///
  /// Offer `grant.openAppSettings()` then. On the web, pages cannot open the
  /// browser's settings (`openAppSettings()` returns false): tell the user to
  /// allow it in the site settings instead. False when a dialog was shown
  /// (the user just answered; if that answer means the system will not ask
  /// again, the next request shows no dialog and reports it), when the
  /// platform does not tell
  /// ([PromptDialog.unknown]), and for [PermissionStatus.restricted], which
  /// the user cannot change either.
  bool get needsSettings =>
      status == PermissionStatus.denied && dialog == PromptDialog.notShown;

  @override
  bool operator ==(Object other) =>
      other is RequestResult &&
      other.status == status &&
      other.dialog == dialog;

  @override
  int get hashCode => Object.hash(status, dialog);

  @override
  String toString() => 'RequestResult($status, dialog: $dialog)';
}

/// Whether the feature behind a permission is on, independent of the
/// permission: for example, location services or Bluetooth.
enum ServiceStatus {
  /// The feature is on.
  enabled,

  /// The feature is off; the user can turn it on in the system settings.
  disabled,

  /// The device does not have the feature.
  notAvailable,

  /// It cannot be told now, for example before the permission is granted.
  unknown,

  /// This platform has no such state for the permission.
  unsupported,
}

/// The outcome of asking the user to turn on the feature behind a
/// permission, such as `grant.bluetooth.requestServiceEnable()` or
/// `grant.location.requestServiceEnable()` of grant_location_gms.
enum ServiceEnableResult {
  /// The feature is on: it already was, or the user turned it on.
  enabled,

  /// The user declined the dialog, so the feature stays off.
  declined,

  /// No dialog was available, so the feature's settings screen opened
  /// instead, and the feature was still off when the user came back.
  settingsOpened,

  /// The device cannot turn the feature on: it lacks the hardware, a device
  /// policy forbids the change, or there is nothing to open. Asking again
  /// will not help.
  notAvailable,

  /// Nothing could be shown, for example because there was no activity or it
  /// went away. The feature is still off; asking again later can work.
  notShown,

  /// Apps cannot ask on this platform (iOS, the web).
  unsupported,
}

/// Thrown when the app is not set up for a permission, for example when an
/// iOS usage description or an Android manifest entry is missing.
final class GrantConfigurationException implements Exception {
  /// Creates the exception.
  const GrantConfigurationException(this.message);

  /// What is missing and how to add it.
  final String message;

  @override
  String toString() => 'GrantConfigurationException: $message';
}

/// Thrown when the platform could not run a permission call, for example
/// when there is no foreground activity on Android.
final class GrantException implements Exception {
  /// Creates the exception.
  const GrantException(this.message);

  /// What went wrong.
  final String message;

  @override
  String toString() => 'GrantException: $message';
}
