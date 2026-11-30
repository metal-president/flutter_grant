import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';

import '../backend.dart';
import '../changes.dart';
import '../permission.dart';
import '../types.dart';
import 'engine.dart';

/// The C callback that Swift bridges call with a result code.
typedef IosCallback = Pointer<NativeFunction<Void Function(Long)>>;

/// Result codes of the Swift bridges.
abstract final class IosCode {
  /// [PermissionStatus.notDetermined].
  static const notDetermined = 0;

  /// [PermissionStatus.granted].
  static const granted = 1;

  /// [PermissionStatus.denied].
  static const denied = 2;

  /// [PermissionStatus.restricted].
  static const restricted = 3;

  /// [PermissionStatus.limited].
  static const limited = 4;

  /// [PermissionStatus.provisional].
  static const provisional = 5;

  /// [PermissionStatus.unsupported].
  static const unsupported = 6;

  /// The usage description in Info.plist is missing.
  static const missingUsageDescription = -1;

  /// The request could not run.
  static const failed = -2;

  /// The app lacks the capability (entitlement) the permission needs.
  static const missingCapability = -4;
}

/// Calls [start] with a callback and completes with the code passed to it.
/// The callback may be called on any thread, once.
Future<int> iosCall(void Function(IosCallback done) start) {
  final result = Completer<int>();
  late final NativeCallable<Void Function(Long)> callable;
  callable = NativeCallable<Void Function(Long)>.listener((int code) {
    callable.close();
    result.complete(code);
  });
  start(callable.nativeFunction);
  return result.future;
}

/// `Dart_PostCObject` (`NativeApi.postCObject`), which Swift bridges use to
/// post change events to a Dart port.
typedef IosPost = Pointer<NativeFunction<Int8 Function(Int64, Pointer<Void>)>>;

/// Events from a Swift bridge that posts to a Dart port whenever something
/// changes: [start] registers the port of an engine with [IosPost] and
/// returns an id, [stop] ends it.
///
/// Events arrive through a port rather than a callback: after a hot restart
/// the old isolate's port is closed, and a post to it is dropped instead of
/// ending the app. [stopEngine] ends every registration of an engine; it runs
/// once per isolate, before the first [start], so that the registrations a
/// hot restart left behind stop posting. Isolates without a Flutter engine
/// register under engine -1 and skip this step.
Stream<void> iosEvents({
  required int Function(int engine, int port, IosPost post) start,
  required void Function(int id) stop,
  required void Function(int engine) stopEngine,
}) {
  late StreamController<void> controller;
  RawReceivePort? port;
  var id = 0;
  controller = StreamController<void>(
    onListen: () {
      port = RawReceivePort((Object? _) {
        if (!controller.isClosed) controller.add(null);
      }, 'grant changes');
      stopStaleWatchers(stopEngine, stopEngine);
      id = start(
        currentEngineId ?? -1,
        port!.sendPort.nativePort,
        NativeApi.postCObject.cast(),
      );
    },
    onCancel: () {
      stop(id);
      port?.close();
      port = null;
    },
  );
  return controller.stream;
}

/// The status for a code of a Swift bridge.
PermissionStatus iosStatus(int code) => switch (code) {
  IosCode.notDetermined => PermissionStatus.notDetermined,
  IosCode.granted => PermissionStatus.granted,
  IosCode.denied => PermissionStatus.denied,
  IosCode.restricted => PermissionStatus.restricted,
  IosCode.limited => PermissionStatus.limited,
  IosCode.provisional => PermissionStatus.provisional,
  _ => PermissionStatus.unsupported,
};

/// The service status for a code of a Swift bridge: 0 enabled, 1 disabled,
/// 2 not available, 3 unknown, anything else unsupported.
ServiceStatus iosServiceStatus(int code) => switch (code) {
  0 => ServiceStatus.enabled,
  1 => ServiceStatus.disabled,
  2 => ServiceStatus.notAvailable,
  3 => ServiceStatus.unknown,
  _ => ServiceStatus.unsupported,
};

/// Throws for the error codes of a Swift bridge. [capability] names the
/// Xcode capability the permission needs, if any.
void checkIosCode(int code, String usageDescription, {String? capability}) {
  if (code == IosCode.missingCapability) {
    throw GrantConfigurationException(
      'Add the ${capability ?? 'required'} capability to the Runner target '
      'in Xcode (Signing & Capabilities).',
    );
  }
  if (code == IosCode.missingUsageDescription) {
    throw GrantConfigurationException(
      'Add $usageDescription to ios/Runner/Info.plist with a sentence that '
      'tells the user why the app needs it. iOS ends the app if it asks '
      'without one.',
    );
  }
  if (code == IosCode.failed) {
    throw const GrantException('iOS could not run the permission request.');
  }
}

/// Whether iOS showed a dialog for a request that went from [before] to
/// [after]. Every iOS dialog ends with a decision, so a status that is still
/// not determined means none was shown (for example App Tracking
/// Transparency while the app is not active). Otherwise a request from not
/// determined, or a changed status, means the user answered a dialog.
PromptDialog iosDialog(PermissionStatus before, PermissionStatus after) {
  if (after == PermissionStatus.notDetermined) return PromptDialog.notShown;
  return before == PermissionStatus.notDetermined || after != before
      ? PromptDialog.shown
      : PromptDialog.notShown;
}

/// A backend over a Swift bridge with a `status()` method and a
/// `request(callback)` method.
///
/// The bridge is asked only when [canPrompt] accepts the current status
/// (by default only [PermissionStatus.notDetermined]); see [iosDialog].
class IosPermissionBackend extends PermissionBackend {
  /// Creates the backend.
  IosPermissionBackend({
    required this.readStatus,
    required this.startRequest,
    required this.usageDescription,
    this.capability,
    this.canPrompt,
    this.readServiceStatus,
    this.changes,
  });

  /// Events when the OS reports a change of the status or service status,
  /// in addition to the app coming back to the foreground.
  final Stream<void> Function()? changes;

  /// The Xcode capability the permission needs, for the error message.
  final String? capability;

  /// Reads the status code.
  final FutureOr<int> Function() readStatus;

  /// Starts the request; the bridge calls `done` with the new status code.
  final void Function(IosCallback done) startRequest;

  /// Whether the dialog can be shown from a status. Defaults to
  /// [PermissionStatus.notDetermined] only.
  final bool Function(PermissionStatus status)? canPrompt;

  /// Reads the service status, if the permission has one.
  final Future<ServiceStatus> Function()? readServiceStatus;

  /// The Info.plist key the request needs, for the error message.
  final String usageDescription;

  @override
  Future<PermissionStatus> status(Permission permission) async {
    final code = await readStatus();
    checkIosCode(code, usageDescription, capability: capability);
    return iosStatus(code);
  }

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    final before = await status(permission);
    final prompts =
        canPrompt?.call(before) ?? before == PermissionStatus.notDetermined;
    if (!prompts) return RequestResult(before, dialog: PromptDialog.notShown);
    final code = await iosCall(startRequest);
    checkIosCode(code, usageDescription, capability: capability);
    final after = iosStatus(code);
    return RequestResult(after, dialog: iosDialog(before, after));
  }

  @override
  Future<ServiceStatus> serviceStatus(Permission permission) =>
      readServiceStatus?.call() ?? Future.value(ServiceStatus.unsupported);

  @override
  Stream<PermissionStatus> statusChanges(Permission permission) =>
      watchChanges(() => status(permission), triggers: changes);

  @override
  Stream<ServiceStatus> serviceStatusChanges(Permission permission) =>
      watchChanges(
        () => serviceStatus(permission),
        triggers: changes,
        emitFirst: true,
      );
}
