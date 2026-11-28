import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Local network permission. Reach it as `grant.localNetwork`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class LocalNetworkPermission extends RequestablePermission {
  const LocalNetworkPermission._() : super('localNetwork');

  @override
  PermissionBackend createBackend() => createLocalNetworkPermissionBackend();
}

/// Adds [localNetwork] to [grant].
extension GrantLocalNetwork on Grant {
  /// Local network permission.
  LocalNetworkPermission get localNetwork => const LocalNetworkPermission._();
}
