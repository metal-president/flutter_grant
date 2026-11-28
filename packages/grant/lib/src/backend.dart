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
}
