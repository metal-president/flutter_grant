import 'changes.dart';
import 'permission.dart';
import 'types.dart';

/// Carries out the calls of a [Permission]: the native implementation of a
/// permission package, or a fake installed by `GrantTesting.install`.
///
/// Packages implement the methods their permission has; the others are
/// never called for that permission.
abstract class PermissionBackend {
  /// Creates a backend.
  const PermissionBackend();

  /// The current state of [permission].
  Future<PermissionStatus> status(Permission permission);

  /// Asks for [permission]. [options] is the permission's own request
  /// options, such as `NotificationRequestOptions`, or null.
  Future<RequestResult> request(Permission permission, Object? options) =>
      throw UnsupportedError('${permission.name} has no request');

  /// Whether the feature behind [permission] is on.
  Future<ServiceStatus> serviceStatus(Permission permission) async =>
      ServiceStatus.unsupported;

  /// Opens the settings screen where the user allows [permission], waits
  /// until the app is back in the foreground and returns the state then.
  /// [options] is the permission's own options, or null.
  Future<PermissionStatus> openSettings(
    Permission permission,
    Object? options,
  ) => throw UnsupportedError('${permission.name} has no settings screen');

  /// The status whenever it changes. By default it is read again each time
  /// the app comes back to the foreground.
  Stream<PermissionStatus> statusChanges(Permission permission) =>
      watchChanges(() => status(permission));

  /// The service status, now and whenever it changes. By default it is read
  /// again each time the app comes back to the foreground.
  Stream<ServiceStatus> serviceStatusChanges(Permission permission) =>
      watchChanges(() => serviceStatus(permission), emitFirst: true);

  /// Whether Android would show a rationale before asking. False elsewhere.
  Future<bool> shouldShowRationale(Permission permission) async => false;

  /// Opens the system settings screen of the feature behind [permission]
  /// (location, Bluetooth, Wi-Fi) and completes once the app is back. False
  /// if there is none on this platform.
  Future<bool> openServiceSettings(Permission permission) async => false;

  /// Asks the user to turn on the feature behind [permission] and returns
  /// its service status afterwards.
  Future<ServiceStatus> requestServiceEnable(Permission permission) async =>
      ServiceStatus.unsupported;

  /// Asks for more of a partly granted permission: precise location, or
  /// more photos. [options] is the permission's own options, or null.
  Future<RequestResult> requestMore(Permission permission, Object? options) =>
      throw UnsupportedError('${permission.name} has no further request');

  /// A call that an add-on package defines on [permission], such as
  /// `requestServiceEnable` of grant_location_gms. Add-ons call their native
  /// code directly; this method lets `FakeGrant` answer for them in tests.
  Future<Object?> callExtension(
    Permission permission,
    String name,
    Object? argument,
  ) => throw UnsupportedError('${permission.name} has no extension $name');
}

/// A backend for every permission and for opening the app's settings, as
/// installed for tests with `GrantTesting.install`.
abstract class GrantBackend extends PermissionBackend {
  /// Creates a backend.
  const GrantBackend();

  /// Opens the app's page in the system settings and completes once the app
  /// is back in the foreground. False if the page could not be opened.
  Future<bool> openAppSettings();
}

/// The backend of a permission that does not exist on this platform.
final class UnsupportedBackend extends PermissionBackend {
  /// Creates the backend.
  const UnsupportedBackend();

  @override
  Future<PermissionStatus> status(Permission permission) async =>
      PermissionStatus.unsupported;

  @override
  Future<RequestResult> request(Permission permission, Object? options) async =>
      const RequestResult(
        PermissionStatus.unsupported,
        dialog: PromptDialog.notShown,
      );

  @override
  Future<PermissionStatus> openSettings(
    Permission permission,
    Object? options,
  ) async => PermissionStatus.unsupported;

  @override
  Future<RequestResult> requestMore(
    Permission permission,
    Object? options,
  ) async => const RequestResult(
    PermissionStatus.unsupported,
    dialog: PromptDialog.notShown,
  );
}
