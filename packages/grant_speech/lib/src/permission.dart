import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Speech recognition permission. Reach it as `grant.speech`.
///
/// iOS only: Android and the web report [PermissionStatus.unsupported].
final class SpeechPermission extends RequestablePermission
    with ServiceStatusPermission {
  const SpeechPermission._() : super('speech');

  @override
  PermissionBackend createBackend() => createSpeechPermissionBackend();
}

/// Adds [speech] to [grant].
extension GrantSpeech on Grant {
  /// Speech recognition permission.
  SpeechPermission get speech => const SpeechPermission._();
}
