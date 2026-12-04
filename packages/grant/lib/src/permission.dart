import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:meta/meta.dart';

import 'backend.dart';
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

  /// The backend that serves this permission now.
  @protected
  PermissionBackend get backend => GrantRegistry.backendFor(this);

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
  ///    returns the current state without asking. Where grant cannot tell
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
  /// ```dart
  /// final status = await grant.camera.ensure(
  ///   explain: (reason) => showWhyDialog(context),
  ///   openSettings: (canOpen) => showSettingsDialog(context, canOpen),
  /// );
  /// ```
  Future<PermissionStatus> ensure({
    Future<bool> Function(ExplainReason reason)? explain,
    Future<bool> Function(bool canOpen)? openSettings,
  }) async {
    final current = await status();
    final raise = current == PermissionStatus.limited && raisesLimited;
    if ((current.isUsable && !raise) ||
        current == PermissionStatus.restricted ||
        current == PermissionStatus.unsupported) {
      return current;
    }
    if (explain != null && !raise) {
      final reason = current == PermissionStatus.notDetermined
          ? ExplainReason.firstTime
          : await shouldShowRationale()
          ? ExplainReason.afterDenial
          : null;
      if (reason != null && !await explain(reason)) return current;
    }
    final result = await request();
    if (!result.needsSettings || openSettings == null) return result.status;
    const canOpen = !kIsWeb;
    if (!await openSettings(canOpen) || !canOpen) return result.status;
    if (this case final SettingsScreenPermission screen) {
      return screen.openSettings();
    }
    await GrantRegistry.openAppSettings();
    return status();
  }
}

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
  /// ```dart
  /// final status = await grant.overlay.ensure(
  ///   explain: () => showWhyDialog(context),
  /// );
  /// ```
  Future<PermissionStatus> ensure({Future<bool> Function()? explain}) async {
    final current = await status();
    if (current.isUsable ||
        current == PermissionStatus.restricted ||
        current == PermissionStatus.unsupported) {
      return current;
    }
    if (explain != null && !await explain()) return current;
    return openSettings();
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
  /// open.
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
  Future<bool> openAppSettings() => GrantRegistry.openAppSettings();
}

/// The entry point of the grant packages. See [Grant].
const grant = Grant._();
