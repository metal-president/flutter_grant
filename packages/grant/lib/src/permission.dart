import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:meta/meta.dart';

import 'backend.dart';
import 'in_progress.dart';
import 'registry.dart';
import 'types.dart';

/// A permission, reached from [grant] through the getter its package adds,
/// such as `grant.camera`.
abstract class Permission {
  /// Creates a permission named [name].
  const Permission(this.name);

  /// The permission's name, such as `camera`. Unique across packages.
  final String name;

  /// Creates the native backend. Called by grant once, the first time the
  /// permission is used; apps do not call it.
  PermissionBackend createBackend();

  /// The backend that serves this permission now. A request made through it
  /// while an equal one (the same permission and options) is in progress
  /// returns the result of that one.
  @protected
  PermissionBackend get backend =>
      SharingBackend(GrantRegistry.backendFor(this));

  /// The current state. Never shows a dialog.
  Future<PermissionStatus> status() => backend.status(this);

  /// The state whenever it changes, for example after the user changed it in
  /// the system settings. Read again each time the app comes back to the
  /// foreground, and on OS notifications where the platform has them.
  ///
  /// Needs the Flutter binding (listening calls
  /// `WidgetsFlutterBinding.ensureInitialized()`): use it in the main
  /// isolate, not in a background isolate.
  Stream<PermissionStatus> get statusChanges => backend.statusChanges(this);

  /// Whether Android suggests that the app explain why it needs the
  /// permission before asking again: the user declined once. Android shows
  /// nothing itself; the app shows its own explanation. Always false on iOS
  /// and the web.
  Future<bool> shouldShowRationale() => backend.shouldShowRationale(this);

  @override
  String toString() => 'grant.$name';
}

/// A permission that the app asks for with a system dialog.
abstract class RequestablePermission extends Permission {
  /// Creates a permission named [name].
  const RequestablePermission(super.name);

  /// Asks the user, if the system still can. The result tells whether a
  /// dialog was shown; see [RequestResult.dialog].
  ///
  /// A call made while the same request is in progress, such as after a
  /// double tap, does not ask again: it returns the same result. Where a
  /// request takes options, only one with the same options is the same. On
  /// the web every call asks the browser, which may leave a request that the
  /// user ignores without an answer.
  Future<RequestResult> request() => backend.request(this, null);

  /// Whether a request can raise [PermissionStatus.limited] to full access,
  /// so that [ensure] asks instead of returning it: true for write-only
  /// calendar access on `grant.calendar`. False by default, where limited
  /// access (some photos or contacts, approximate location) is what the user
  /// chose.
  @protected
  bool get raisesLimited => false;

  /// Makes the permission usable if the user agrees, in one call: explains
  /// it, asks for it, and offers the settings when only they can change it.
  /// Returns the state at the end.
  ///
  /// 1. Returns the current state without showing anything when it is
  ///    usable ([PermissionStatus.isUsable]), [PermissionStatus.restricted]
  ///    or [PermissionStatus.unsupported]. The exception is
  ///    [PermissionStatus.limited] where a request can raise it to full
  ///    access ([raisesLimited]), as for write-only calendar access: then it
  ///    goes on with step 3, without [explain], since the system may not
  ///    show its dialog again.
  /// 2. Calls [explain] before asking: with [ExplainReason.firstTime] when
  ///    the app has not asked yet, and with [ExplainReason.afterDenial] when
  ///    Android suggests explaining after the user declined. The app shows
  ///    its own explanation (or nothing) and returns whether to go on; false
  ///    returns the current state without asking. So does a permission that
  ///    became usable in the meantime. Where grant cannot tell
  ///    whether the system shows its dialog, as on the web, it explains
  ///    anyway, so the system may still show none after [explain].
  /// 3. Calls [request].
  /// 4. When only the settings can change it ([RequestResult.needsSettings]),
  ///    calls [openSettings] with whether the app can open them (false on
  ///    the web, where the user changes it in the browser's site settings).
  ///    If it returns true and they can open, opens the permission's own
  ///    settings screen (see [SettingsScreenPermission]) or else the app's
  ///    page, and returns the state once the user is back.
  ///
  /// Leave out [explain] or [openSettings] to skip that step.
  ///
  /// A call made while another [ensure] of this permission is in progress,
  /// such as after a double tap, shows nothing: it returns the result of
  /// that one, and its own [explain] and [openSettings] are not called. On
  /// the web this ends once the browser is asked, as for [request]. On iOS a
  /// call starts over when the app was in the background since iOS was
  /// asked, as iOS may never answer then, or while the settings are open
  /// beside the app.
  ///
  /// [explain] and [openSettings] must return a future that always completes,
  /// also when the app's dialog goes away without an answer: until then every
  /// [ensure] of this permission waits. For the same reason they must not
  /// wait for [ensure] of the same permission, nor for one of another
  /// permission whose callback waits for this one. A call from the callback
  /// itself throws a [StateError] then; one from a button of the dialog would
  /// wait forever. [request] can be called there.
  ///
  /// ```dart
  /// final status = await grant.camera.ensure(
  ///   explain: (reason) => showWhyDialog(context),
  ///   openSettings: (canOpen) => showSettingsDialog(context, canOpen),
  /// );
  /// ```
  Future<PermissionStatus> ensure({
    Future<bool> Function(ExplainReason reason)? explain,
    Future<bool> Function(bool canOpen)? openSettings,
  }) => callsInProgress.share(
    this,
    'ensure',
    null,
    (call) => _ensure(call, explain, openSettings),
  );

  Future<PermissionStatus> _ensure(
    CallInProgress call,
    Future<bool> Function(ExplainReason reason)? explain,
    Future<bool> Function(bool canOpen)? openSettings,
  ) async {
    final current = await status();
    if (!_canAsk(current)) return current;
    if (explain != null && current != PermissionStatus.limited) {
      final reason = current == PermissionStatus.notDetermined
          ? ExplainReason.firstTime
          : await shouldShowRationale()
          ? ExplainReason.afterDenial
          : null;
      if (reason != null) {
        final goOn = await call.callback(() => explain(reason));
        // Another request may have ended while the explanation was open.
        final now = await status();
        if (!goOn || !_canAsk(now)) return now;
      }
    }
    final result = await call.ask(request);
    if (!result.needsSettings || openSettings == null) return result.status;
    const canOpen = !kIsWeb;
    if (!await call.callback(() => openSettings(canOpen)) || !canOpen) {
      return result.status;
    }
    if (this case final SettingsScreenPermission screen) {
      return call.openSettings(screen.openSettings);
    }
    await call.openSettings(GrantRegistry.openAppSettings);
    return status();
  }

  /// Whether [ensure] asks from [status].
  bool _canAsk(PermissionStatus status) =>
      status == PermissionStatus.limited ? raisesLimited : _isOpen(status);
}

/// Whether the user may still allow a permission that is not usable.
bool _isOpen(PermissionStatus status) =>
    !status.isUsable &&
    status != PermissionStatus.restricted &&
    status != PermissionStatus.unsupported;

/// A permission with a settings screen of its own: every
/// [SettingsPermission], and some requestable ones, such as notifications.
///
/// ```dart
/// if (permission is SettingsScreenPermission) {
///   await permission.openSettings();
/// }
/// ```
mixin SettingsScreenPermission on Permission {
  /// Opens the settings screen for this permission, waits until the user
  /// comes back to the app and returns the state then.
  ///
  /// Returns [PermissionStatus.granted] without opening anything when this
  /// OS version does not need the permission, and the current state when
  /// the screen could not be opened.
  ///
  /// On Android, a call made while the same screen is open, such as after a
  /// double tap, does not open it again: it returns the same result.
  Future<PermissionStatus> openSettings() => backend.openSettings(this, null);
}

/// A permission that the user can only allow in the system settings, such
/// as display over other apps.
abstract class SettingsPermission extends Permission
    with SettingsScreenPermission {
  /// Creates a permission named [name].
  const SettingsPermission(super.name);

  /// Makes the permission usable if the user agrees, in one call: explains
  /// it, opens its settings screen and returns the state once the user is
  /// back.
  ///
  /// 1. Returns the current state without showing anything when it is
  ///    usable ([PermissionStatus.isUsable]), [PermissionStatus.restricted]
  ///    or [PermissionStatus.unsupported].
  /// 2. Calls [explain] before leaving the app. The app shows its own
  ///    explanation (or nothing) and returns whether to go on; false returns
  ///    the current state without opening the screen.
  /// 3. Calls [openSettings].
  ///
  /// Leave out [explain] to open the screen right away.
  ///
  /// A call made while another [ensure] of this permission is in progress,
  /// such as after a double tap, shows nothing: it returns the result of
  /// that one, and its own [explain] is not called.
  ///
  /// [explain] must return a future that always completes, also when the app's
  /// dialog goes away without an answer: until then every [ensure] of this
  /// permission waits. For the same reason it must not wait for [ensure]
  /// of the same permission, nor for one of another permission whose callback
  /// waits for this one. A call from the callback itself throws a
  /// [StateError] then; one from a button of the dialog would wait forever.
  ///
  /// ```dart
  /// final status = await grant.overlay.ensure(
  ///   explain: () => showWhyDialog(context),
  /// );
  /// ```
  Future<PermissionStatus> ensure({Future<bool> Function()? explain}) =>
      callsInProgress.share(
        this,
        'ensure',
        null,
        (call) => _ensure(call, explain),
      );

  Future<PermissionStatus> _ensure(
    CallInProgress call,
    Future<bool> Function()? explain,
  ) async {
    final current = await status();
    if (!_isOpen(current)) return current;
    if (explain != null) {
      final goOn = await call.callback(explain);
      // The user may have allowed it while the explanation was open.
      final now = await status();
      if (!goOn || !_isOpen(now)) return now;
    }
    return call.openSettings(openSettings);
  }
}

/// A permission whose feature can be off on its own, such as location
/// services or Bluetooth.
mixin ServiceStatusPermission on Permission {
  /// Whether the feature is on. Independent of the permission.
  ///
  /// Returns [ServiceStatus.unknown] when the platform cannot tell (for
  /// example Bluetooth on iOS before it is allowed, since reading it would
  /// show the permission dialog) rather than throwing. Only an unexpected
  /// failure of the platform call throws.
  Future<ServiceStatus> serviceStatus() => backend.serviceStatus(this);

  /// The service status now, then whenever it changes. Needs the Flutter
  /// binding, like [Permission.statusChanges].
  Stream<ServiceStatus> get serviceStatusChanges =>
      backend.serviceStatusChanges(this);

  /// Opens the system settings screen of the feature (such as location or
  /// Bluetooth settings) and completes once the user is back. False if the
  /// platform has no such screen for apps (iOS, the web) or it could not
  /// open. A call made while the screen is open does not open it again: it
  /// returns the same result.
  Future<bool> openServiceSettings() => backend.openServiceSettings(this);
}

/// The entry point of the grant packages.
///
/// Each permission package adds a getter, such as `grant.camera`:
///
/// ```dart
/// final result = await grant.camera.request();
/// ```
final class Grant {
  const Grant._();

  /// Opens the app's page in the system settings and completes once the user
  /// comes back to the app. False if the page could not be opened (always
  /// on the web).
  ///
  /// On Android, a call made while the page is open, such as after a double
  /// tap, does not open it again: it returns the same result. On iOS, both
  /// calls of a double tap return true once the user is back.
  Future<bool> openAppSettings() => GrantRegistry.openAppSettings();
}

/// The entry point of the grant packages. See [Grant].
const grant = Grant._();
