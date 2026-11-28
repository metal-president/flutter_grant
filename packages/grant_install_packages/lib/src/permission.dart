import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Installing packages (unknown app sources) permission. Reach it as `grant.installPackages`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class InstallPackagesPermission extends SettingsPermission {
  const InstallPackagesPermission._() : super('installPackages');

  @override
  PermissionBackend createBackend() => createInstallPackagesPermissionBackend();
}

/// Adds [installPackages] to [grant].
extension GrantInstallPackages on Grant {
  /// Installing packages (unknown app sources) permission.
  InstallPackagesPermission get installPackages =>
      const InstallPackagesPermission._();
}
