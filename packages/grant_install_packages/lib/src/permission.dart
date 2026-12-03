import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Install unknown apps permission. Reach it as `grant.installPackages`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class InstallPackagesPermission extends SettingsPermission {
  const InstallPackagesPermission._() : super('installPackages');

  @override
  PermissionBackend createBackend() => createInstallPackagesPermissionBackend();
}

/// Adds [installPackages] to [grant].
extension GrantInstallPackages on Grant {
  /// Install unknown apps permission.
  InstallPackagesPermission get installPackages =>
      const InstallPackagesPermission._();
}
