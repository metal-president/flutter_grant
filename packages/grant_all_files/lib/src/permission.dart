import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// All files access permission. Reach it as `grant.allFiles`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class AllFilesPermission extends SettingsPermission {
  const AllFilesPermission._() : super('allFiles');

  @override
  PermissionBackend createBackend() => createAllFilesPermissionBackend();
}

/// Adds [allFiles] to [grant].
extension GrantAllFiles on Grant {
  /// All files access permission.
  AllFilesPermission get allFiles => const AllFilesPermission._();
}
