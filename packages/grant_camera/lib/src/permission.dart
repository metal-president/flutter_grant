import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Camera permission. Reach it as `grant.camera`.
///
/// Supported on iOS, Android and the web.
final class CameraPermission extends RequestablePermission {
  const CameraPermission._() : super('camera');

  @override
  PermissionBackend createBackend() => createCameraPermissionBackend();
}

/// Adds [camera] to [grant].
extension GrantCamera on Grant {
  /// Camera permission.
  CameraPermission get camera => const CameraPermission._();
}
