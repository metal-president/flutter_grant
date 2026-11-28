import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Media library (music and audio) permission. Reach it as `grant.mediaLibrary`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class MediaLibraryPermission extends RequestablePermission {
  const MediaLibraryPermission._() : super('mediaLibrary');

  @override
  PermissionBackend createBackend() => createMediaLibraryPermissionBackend();
}

/// Adds [mediaLibrary] to [grant].
extension GrantMediaLibrary on Grant {
  /// Media library (music and audio) permission.
  MediaLibraryPermission get mediaLibrary => const MediaLibraryPermission._();
}
