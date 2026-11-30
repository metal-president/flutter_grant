import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../changes.dart';

import '../backend.dart';
import '../permission.dart';
import '../types.dart';

/// Whether the page runs in a secure context (HTTPS or localhost). The
/// browser hides the permission APIs otherwise.
bool get isSecureContext => web.window.isSecureContext;

/// The state of [name] in the Permissions API (`navigator.permissions`), or
/// null if the browser does not support the API or that name.
Future<PermissionStatus?> queryPermission(String name) async {
  try {
    final status = await web.window.navigator.permissions
        .query({'name': name}.jsify()! as JSObject)
        .toDart;
    return webPermissionState(status.state);
  } catch (_) {
    return null;
  }
}

/// The status for a browser permission state: `granted`, `denied` or
/// `prompt` (also used by the Notification API, as `default`).
PermissionStatus webPermissionState(String state) => switch (state) {
  'granted' => PermissionStatus.granted,
  'denied' => PermissionStatus.denied,
  _ => PermissionStatus.notDetermined,
};

/// A backend for a browser permission.
///
/// The browser does not tell whether it showed a prompt. When the state was
/// already decided it shows none, so the result says
/// [PromptDialog.notShown]; otherwise [PromptDialog.unknown].
class WebPermissionBackend extends PermissionBackend {
  /// Creates the backend.
  WebPermissionBackend({
    required this.readStatus,
    required this.ask,
    this.changes,
  });

  /// Events when the browser reports a change, in addition to the page
  /// coming back to the foreground.
  final Stream<void> Function()? changes;

  /// Reads the state, or null if the browser cannot tell without asking.
  /// [PermissionStatus.unsupported] if the browser lacks the feature.
  final Future<PermissionStatus?> Function() readStatus;

  /// Asks and returns the new state.
  final Future<PermissionStatus> Function() ask;

  @override
  Future<PermissionStatus> status(Permission permission) async {
    if (!isSecureContext) return PermissionStatus.unsupported;
    return await readStatus() ?? PermissionStatus.notDetermined;
  }

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    if (!isSecureContext) {
      return const RequestResult(
        PermissionStatus.unsupported,
        dialog: PromptDialog.notShown,
      );
    }
    final before = await readStatus();
    if (before != null && before != PermissionStatus.notDetermined) {
      return RequestResult(before, dialog: PromptDialog.notShown);
    }
    return RequestResult(await ask(), dialog: PromptDialog.unknown);
  }

  @override
  Stream<PermissionStatus> statusChanges(Permission permission) =>
      watchChanges(() => status(permission), triggers: changes);

  /// Browsers have no settings screen a page can open: returns the status.
  @override
  Future<PermissionStatus> openSettings(
    Permission permission,
    Object? options,
  ) => status(permission);

  /// Browsers grant nothing in part: returns the status.
  @override
  Future<RequestResult> requestMore(
    Permission permission,
    Object? options,
  ) async =>
      RequestResult(await status(permission), dialog: PromptDialog.notShown);
}

/// An event each time the Permissions API reports a change of [name]. No
/// events if the browser does not support the API or that name.
Stream<void> webPermissionChanges(String name) {
  late StreamController<void> controller;
  web.PermissionStatus? status;
  JSFunction? handler;
  var cancelled = false;
  controller = StreamController<void>(
    onListen: () async {
      try {
        status = await web.window.navigator.permissions
            .query({'name': name}.jsify()! as JSObject)
            .toDart;
        // Cancelled while the query ran: add no listener that nothing removes.
        if (cancelled) return;
        handler = ((web.Event _) {
          if (!controller.isClosed) controller.add(null);
        }).toJS;
        status!.addEventListener('change', handler);
      } catch (_) {
        // Not supported: changes come only from the page returning.
      }
    },
    onCancel: () {
      cancelled = true;
      final h = handler;
      if (h != null) status?.removeEventListener('change', h);
    },
  );
  return controller.stream;
}

/// Asks for the camera ([video]) or microphone ([audio]) by opening a media
/// stream, which is stopped right away.
Future<PermissionStatus> requestMedia({
  bool video = false,
  bool audio = false,
}) async {
  try {
    final stream = await web.window.navigator.mediaDevices
        .getUserMedia(
          web.MediaStreamConstraints(video: video.toJS, audio: audio.toJS),
        )
        .toDart;
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
    return PermissionStatus.granted;
  } catch (error) {
    final known = await queryPermission(video ? 'camera' : 'microphone');
    if (known != null) return known;
    // Without the Permissions API, only the error tells.
    return '$error'.contains('NotAllowedError')
        ? PermissionStatus.denied
        : PermissionStatus.notDetermined;
  }
}
