import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';

/// The backend on the web.
PermissionBackend createCameraPermissionBackend() => WebPermissionBackend(
  readStatus: () => queryPermission('camera'),
  ask: () => requestMedia(video: true),
  changes: () => webPermissionChanges('camera'),
);
