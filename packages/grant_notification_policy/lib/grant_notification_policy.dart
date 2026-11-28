/// Do Not Disturb access (notification policy) permission for Flutter apps.
///
/// ```dart
/// final status = await grant.notificationPolicy.openSettings();
/// ```
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
///
/// Re-exports `package:grant`.
library;

export 'package:grant/grant.dart';

export 'src/permission.dart';
