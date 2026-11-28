/// Motion and fitness (activity recognition) permission for Flutter apps.
///
/// ```dart
/// final result = await grant.motion.request();
/// ```
///
/// Supported on iOS, Android and the web.
///
/// Re-exports `package:grant`.
library;

export 'package:grant/grant.dart';

export 'src/permission.dart';
