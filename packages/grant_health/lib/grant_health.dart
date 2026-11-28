/// Health data permission for Flutter apps.
///
/// ```dart
/// final result = await grant.health
///     .withIosTypes(read: {'HKQuantityTypeIdentifierStepCount'})
///     .request();
/// ```
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
///
/// Re-exports `package:grant`.
library;

export 'package:grant/grant.dart';

export 'src/permission.dart';
