import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Phone and call log permission. Reach it as `grant.phone`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class PhonePermission extends RequestablePermission {
  const PhonePermission._() : super('phone');

  @override
  PermissionBackend createBackend() => createPhonePermissionBackend();
}

/// Adds [phone] to [grant].
extension GrantPhone on Grant {
  /// Phone and call log permission.
  PhonePermission get phone => const PhonePermission._();
}
