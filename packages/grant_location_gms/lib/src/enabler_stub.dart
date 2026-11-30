import 'package:grant_location/grant_location.dart';

import 'service_enable.dart';

/// Apps cannot ask to turn on location services on this platform.
Future<ServiceEnableResult> enableLocationService(
  LocationPermission permission, {
  bool highAccuracy = false,
}) async => ServiceEnableResult.unsupported;
