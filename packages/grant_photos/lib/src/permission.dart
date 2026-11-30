import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Photo library permission. Reach it as `grant.photos`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class PhotosPermission extends RequestablePermission {
  const PhotosPermission._() : super('photos');

  /// Lets the user change which photos the app can see, while access is
  /// [PermissionStatus.limited]: the iOS limited library picker, or on
  /// Android 14 and later the system photo picker. Completes when it closes,
  /// with the status then. Otherwise returns the status without showing
  /// anything.
  Future<RequestResult> presentLimitedPicker() =>
      backend.requestMore(this, null);

  @override
  PermissionBackend createBackend() => createPhotosPermissionBackend();
}

/// Adds [photos] to [grant].
extension GrantPhotos on Grant {
  /// Photo library permission.
  PhotosPermission get photos => const PhotosPermission._();
}

/// Add-only photo library permission. Reach it as `grant.photosAdd`.
///
/// Saving photos and videos without reading the library. Apps that only save images should use this instead of `grant.photos`.
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class PhotosAddPermission extends RequestablePermission {
  const PhotosAddPermission._() : super('photosAdd');

  @override
  PermissionBackend createBackend() => createPhotosAddPermissionBackend();
}

/// Adds [photosAdd] to [grant].
extension GrantPhotosAdd on Grant {
  /// Add-only photo library permission.
  PhotosAddPermission get photosAdd => const PhotosAddPermission._();
}
