/// Location at all times (background location) permission for Flutter apps.
///
/// ```dart
/// final result = await grant.locationAlways.request();
/// ```
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
///
/// Re-exports `package:grant` and `package:grant_location`, so `grant.location` is available too.
library;

export 'package:grant/grant.dart';
export 'package:grant_location/grant_location.dart';

export 'src/permission.dart';
