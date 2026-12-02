import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';

/// The backend on the web.
PermissionBackend createMicrophonePermissionBackend() => WebPermissionBackend(
  readStatus: () => queryPermission('microphone'),
  ask: () => requestMedia(audio: true),
  changes: () => webPermissionChanges('microphone'),
);
