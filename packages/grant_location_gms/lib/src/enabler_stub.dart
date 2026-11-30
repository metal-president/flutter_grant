import 'package:grant_location/grant_location.dart';

/// Apps cannot ask to turn on location services on this platform.
Future<ServiceEnableResult> enableLocationService(
  LocationPermission permission, {
  bool highAccuracy = false,
}) async => ServiceEnableResult.unsupported;
