import 'dart:async';
import 'dart:io' show Platform;

import 'package:grant_location/grant_location.dart';
import 'package:jni/jni.dart';

import 'native/android_bindings.g.dart';

/// Android: the Play Services dialog. iOS and others: unsupported.
Future<ServiceEnableResult> enableLocationService(
  LocationPermission permission, {
  bool highAccuracy = false,
}) async {
  if (!Platform.isAndroid) return ServiceEnableResult.unsupported;
  // No location hardware: nothing to ask, whether or not Play Services work.
  if (await permission.serviceStatus() == ServiceStatus.notAvailable) {
    return ServiceEnableResult.notAvailable;
  }
  return resolveServiceEnable(await _requestEnable(highAccuracy), permission);
}

/// Turns the bridge's result into the answer. An unexpected failure ("e:")
/// throws a [GrantException].
///
/// "on" is enabled and "cannot" (no location hardware, or a policy) is not
/// available. Without Play Services ("unavailable") the location settings
/// open; if they cannot open, location cannot be turned on here at all.
/// Otherwise the service status decides: on is enabled, else the reason.
///
/// The bridge answers calls at the same time together, so each of them comes
/// here: [ServiceStatusPermission.openServiceSettings] opens the settings once
/// for all of them.
Future<ServiceEnableResult> resolveServiceEnable(
  String result,
  LocationPermission permission,
) async {
  if (result.startsWith('e:')) {
    throw GrantException(
      'Google Play services could not check the location settings: '
      '${result.substring(2)}',
    );
  }
  if (result == 'on') return ServiceEnableResult.enabled;
  if (result == 'cannot') return ServiceEnableResult.notAvailable;
  final opened =
      result == 'unavailable' && await permission.openServiceSettings();
  if (await permission.serviceStatus() == ServiceStatus.enabled) {
    return ServiceEnableResult.enabled;
  }
  return switch (result) {
    'unavailable' when !opened => ServiceEnableResult.notAvailable,
    'unavailable' => ServiceEnableResult.settingsOpened,
    'notshown' => ServiceEnableResult.notShown,
    _ => ServiceEnableResult.declined,
  };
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
