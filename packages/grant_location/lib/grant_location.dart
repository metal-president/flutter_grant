/// Location (while in use) permission for Flutter apps.
///
/// ```dart
/// final result = await grant.location.request();
/// ```
///
/// Supported on iOS, Android and the web.
///
/// Re-exports `package:grant`.
library;

export 'package:grant/grant.dart';

export 'src/permission.dart';
