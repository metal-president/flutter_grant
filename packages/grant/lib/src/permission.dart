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

  /// Whether Android would show a rationale before asking: the user declined
  /// once, so the app should explain why it needs the permission. Always
  /// false on iOS and the web.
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
/// as drawing over other apps.
abstract class SettingsPermission extends Permission
    with SettingsScreenPermission {
  /// Creates a permission named [name].
  const SettingsPermission(super.name);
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
