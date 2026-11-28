import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Siri permission. Reach it as `grant.siri`.
///
/// iOS only: Android and the web report [PermissionStatus.unsupported].
final class SiriPermission extends RequestablePermission {
  const SiriPermission._() : super('siri');

  @override
  PermissionBackend createBackend() => createSiriPermissionBackend();
}

/// Adds [siri] to [grant].
extension GrantSiri on Grant {
  /// Siri permission.
  SiriPermission get siri => const SiriPermission._();
}
