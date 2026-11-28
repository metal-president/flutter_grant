import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// SMS and MMS permission. Reach it as `grant.sms`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class SmsPermission extends RequestablePermission {
  const SmsPermission._() : super('sms');

  @override
  PermissionBackend createBackend() => createSmsPermissionBackend();
}

/// Adds [sms] to [grant].
extension GrantSms on Grant {
  /// SMS and MMS permission.
  SmsPermission get sms => const SmsPermission._();
}
