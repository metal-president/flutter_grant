import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';

/// The backend on the web.
PermissionBackend createLocationPermissionBackend() => WebPermissionBackend(
  readStatus: () => queryPermission('geolocation'),
  ask: () {
    final result = Completer<PermissionStatus>();
    web.window.navigator.geolocation.getCurrentPosition(
      ((web.GeolocationPosition _) => result.complete(
        PermissionStatus.granted,
      )).toJS,
      ((web.GeolocationPositionError error) => result.complete(
        // 1 is PERMISSION_DENIED; other errors mean it was allowed.
        error.code == 1 ? PermissionStatus.denied : PermissionStatus.granted,
      )).toJS,
    );
    return result.future;
  },
  changes: () => webPermissionChanges('geolocation'),
);
