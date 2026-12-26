import 'backend.dart';
import 'in_progress.dart';
import 'native/app_settings.dart' as native;
import 'permission.dart';

/// Where permissions find their backend.
///
/// Each permission package creates its native backend the first time the
/// permission is used. `GrantTesting.install` puts one backend in front of
/// all of them.
abstract final class GrantRegistry {
  static final _backends = <String, PermissionBackend>{};
  static GrantBackend? _override;

  /// The backend that serves [permission].
  static PermissionBackend backendFor(Permission permission) =>
      _override ??
      _backends.putIfAbsent(permission.name, permission.createBackend);

  /// Opens the app's settings through the installed backend, or natively.
  static Future<bool> openAppSettings() => callsInProgress.share(
    null,
    'openAppSettings',
    null,
    (call) =>
        call.openSettings(_override?.openAppSettings ?? native.openAppSettings),
  );

  /// Sends every call to [backend] until [reset]. For tests; use
  /// `GrantTesting.install` from `package:grant/testing.dart`.
  static void install(GrantBackend backend) => _replace(backend);

  /// Goes back to the native backends.
  static void reset() => _replace(null);

  static void _replace(GrantBackend? backend) {
    _override = backend;
    callsInProgress = CallsInProgress();
  }
}
