import 'dart:async';
import 'dart:io' show Platform;

import 'package:grant_location/grant_location.dart';
import 'package:jni/jni.dart';

import 'native/android_bindings.g.dart';

/// Android: the Play Services dialog. iOS and others: unsupported.
Future<ServiceEnableResult> enableLocationService(
  LocationPermission permission, {
  bool highAccuracy = false,
}) async => Platform.isAndroid
    ? askToEnable(permission, _requestEnable, highAccuracy: highAccuracy)
    : ServiceEnableResult.unsupported;

/// Asks with [request], the bridge on a device, and turns its result into the
/// answer. An unexpected failure ("e:") throws a [GrantException].
///
/// "on" is enabled. Otherwise the service status decides: on is enabled, else
/// the reason. "cannot" (no location hardware, or a policy) is not available.
/// Without Play Services ("unavailable") the location settings open; if they
/// cannot open, location cannot be turned on here at all.
///
/// The bridge answers calls at the same time together, so each of them opens
/// the settings: [ServiceStatusPermission.openServiceSettings] does it once
/// for all of them.
Future<ServiceEnableResult> askToEnable(
  LocationPermission permission,
  Future<String> Function(bool highAccuracy) request, {
  bool highAccuracy = false,
}) async {
  final before = await permission.serviceStatus();
  // No location hardware: nothing to ask, whether or not Play Services work.
  if (before == ServiceStatus.notAvailable) {
    return ServiceEnableResult.notAvailable;
  }
  // Play Services can show the dialog for the location accuracy even though
  // the request does not need it.
  if (before == ServiceStatus.enabled && !highAccuracy) {
    return ServiceEnableResult.enabled;
  }
  final result = await request(highAccuracy);
  if (result.startsWith('e:')) {
    throw GrantException(
      'Google Play services could not check the location settings: '
      '${result.substring(2)}',
    );
  }
  Future<bool> isOn() async =>
      await permission.serviceStatus() == ServiceStatus.enabled;
  if (result == 'on' || await isOn()) return ServiceEnableResult.enabled;
  switch (result) {
    case 'cannot':
      return ServiceEnableResult.notAvailable;
    case 'notshown':
      return ServiceEnableResult.notShown;
    case 'unavailable':
      break;
    default:
      return ServiceEnableResult.declined;
  }
  if (!await permission.openServiceSettings()) {
    return ServiceEnableResult.notAvailable;
  }
  return await isOn()
      ? ServiceEnableResult.enabled
      : ServiceEnableResult.settingsOpened;
}

Future<String> _requestEnable(bool highAccuracy) {
  final done = Completer<String>();
  GrantLocationGmsBridge.requestEnable(
    highAccuracy,
    GrantLocationGmsBridge$ResultListener.implement(
      $GrantLocationGmsBridge$ResultListener(
        onResult: (r) => done.complete(r.toDartString(releaseOriginal: true)),
        onResult$async: true,
      ),
    ),
  );
  return done.future;
}
