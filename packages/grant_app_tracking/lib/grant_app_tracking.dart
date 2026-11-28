/// App tracking (App Tracking Transparency) permission for Flutter apps.
///
/// ```dart
/// final result = await grant.appTracking.request();
/// ```
///
/// iOS only: Android and the web report [PermissionStatus.unsupported].
///
/// Re-exports `package:grant`.
library;

export 'package:grant/grant.dart';

export 'src/permission.dart';
