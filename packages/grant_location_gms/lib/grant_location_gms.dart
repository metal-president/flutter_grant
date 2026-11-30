/// Asks the user to turn on location services with the Google Play services
/// dialog: adds `grant.location.requestServiceEnable()`.
///
/// ```dart
/// final result = await grant.location.requestServiceEnable();
/// ```
///
/// Android only: iOS and the web return `ServiceEnableResult.unsupported`,
/// since apps cannot ask there.
/// Kept apart from `grant_location` so that apps without Google Play
/// services (for example on F-Droid) do not depend on it.
///
/// Re-exports `package:grant_location`.
library;

export 'package:grant_location/grant_location.dart';

export 'src/service_enable.dart';
