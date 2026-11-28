/// SMS and MMS permission for Flutter apps.
///
/// ```dart
/// final result = await grant.sms.request();
/// ```
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
///
/// Re-exports `package:grant`.
library;

export 'package:grant/grant.dart';

export 'src/permission.dart';
