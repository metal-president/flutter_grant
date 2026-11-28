import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Microphone permission. Reach it as `grant.microphone`.
///
/// Supported on iOS, Android and the web.
final class MicrophonePermission extends RequestablePermission {
  const MicrophonePermission._() : super('microphone');

  @override
  PermissionBackend createBackend() => createMicrophonePermissionBackend();
}

/// Adds [microphone] to [grant].
extension GrantMicrophone on Grant {
  /// Microphone permission.
  MicrophonePermission get microphone => const MicrophonePermission._();
}
