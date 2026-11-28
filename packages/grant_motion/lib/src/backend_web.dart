import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';

/// The backend on the web.
PermissionBackend createMotionPermissionBackend() => WebPermissionBackend(
  readStatus: () async {
    final event = _deviceMotionEvent;
    if (event == null) return PermissionStatus.unsupported;
    // Only iOS Safari asks; the state is not readable before asking.
    return event.has('requestPermission') ? null : PermissionStatus.granted;
  },
  ask: () async {
    try {
      final state = await (_deviceMotionEvent!.callMethod<JSPromise<JSString>>(
        'requestPermission'.toJS,
      )).toDart;
      return webPermissionState(state.toDart);
    } catch (_) {
      // Safari refuses unless called from a user gesture, such as a tap.
      return PermissionStatus.notDetermined;
    }
  },
);

@JS('DeviceMotionEvent')
external JSObject? get _deviceMotionEvent;
