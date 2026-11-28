import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Photo library permission. Reach it as `grant.photos`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class PhotosPermission extends RequestablePermission {
  const PhotosPermission._() : super('photos');

  @override
  PermissionBackend createBackend() => createPhotosPermissionBackend();
}

/// Adds [photos] to [grant].
extension GrantPhotos on Grant {
  /// Photo library permission.
  PhotosPermission get photos => const PhotosPermission._();
}
