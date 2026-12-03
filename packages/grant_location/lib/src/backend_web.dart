import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';

import 'web_status.dart';

/// The backend on the web.
PermissionBackend createLocationPermissionBackend() => WebPermissionBackend(
  readStatus: _readStatus,
  ask: () async => statusAfterAsking(await _askPosition(), _readStatus),
  changes: () => webPermissionChanges('geolocation'),
);

Future<PermissionStatus?> _readStatus() => queryPermission('geolocation');

/// Asks the browser for the position once: null when it came, otherwise the
/// code of the error.
Future<int?> _askPosition() {
  final result = Completer<int?>();
  web.window.navigator.geolocation.getCurrentPosition(
    ((web.GeolocationPosition _) => result.complete(null)).toJS,
    ((web.GeolocationPositionError error) => result.complete(error.code)).toJS,
  );
  return result.future;
}
