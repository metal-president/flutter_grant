import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import 'backend.dart';
import 'permission.dart';
import 'types.dart';

/// The calls that ask the user and have not ended yet, of this isolate.
/// `GrantTesting.install` and `GrantTesting.reset` replace it, so that a
/// call a test left open does not reach the next test.
CallsInProgress callsInProgress = CallsInProgress();

/// Runs one call at a time for each permission, method and options: a call
/// made while an equal one is in progress gets its result.
final class CallsInProgress {
  final _calls = <Object, CallInProgress>{};

  /// The result of [run], or of the equal call in progress. An error reaches
  /// every caller. Nothing is kept once the call has ended.
  Future<T> share<T>(
    Permission permission,
    String method,
    Object? options,
    Future<T> Function(CallInProgress call) run,
  ) {
    // The permission itself, not its name: permissions with the same name can
    // ask for different things, such as other health data types.
    final key = (permission, method, options);
    final running = _calls[key];
    if (running != null && Zone.current[running] != null) {
      return Future.error(
        StateError(
          '$permission.$method() was called from its own callback, where it '
          'would wait for itself. Return from the callback first.',
        ),
        StackTrace.current,
      );
    }
    // Each caller gets a future of its own: an error does not cross from one
    // error zone to another.
    final caller = Completer<T>();
    if (running != null && running._joinable) {
      running._callers.add(caller);
    } else {
      final call = _calls[key] = CallInProgress._().._callers.add(caller);
      _run(key, call, run);
    }
    return caller.future;
  }

  Future<void> _run(
    Object key,
    CallInProgress call,
    Future<Object?> Function(CallInProgress call) run,
  ) async {
    void Function(Completer<Object?> caller) end;
    try {
      final result = await run(call);
      end = (caller) => caller.complete(result);
    } catch (error, stackTrace) {
      end = (caller) => caller.completeError(error, stackTrace);
    }
    // A later call may have taken its place; see [CallInProgress.ask].
    if (identical(_calls[key], call)) _calls.remove(key);
    call._callers.forEach(end);
  }
}

/// One call of [CallsInProgress].
final class CallInProgress {
  CallInProgress._();

  final _callers = <Completer<Object?>>[];

  /// Whether an equal call waits for this one. If not, it runs on its own and
  /// takes the place of this one.
  var _joinable = true;

  /// Runs [callback], one of the app's. An equal call made from it throws,
  /// since the two would wait for each other.
  T callback<T>(T Function() callback) =>
      runZoned(callback, zoneValues: {this: true});

  /// Runs [request], which waits for the system to answer.
  ///
  /// Some requests never end, and the calls after them must not wait for them:
  ///
  /// - A browser may leave a prompt that the user ignores without an answer,
  ///   so on the web no call joins while the browser is asked. The browser
  ///   decides what to show.
  /// - iOS may show no dialog and report nothing, for example to a request
  ///   made in the background. An app that comes back to the foreground has
  ///   its answer, or gets none: from then on no call joins.
  ///
  /// Android always answers: `GrantBridge` ends a request whose activity goes
  /// away.
  Future<T> ask<T>(Future<T> Function() request) async {
    AppLifecycleListener? listener;
    if (kIsWeb) {
      _joinable = false;
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        listener = AppLifecycleListener(onResume: () => _joinable = false);
      } catch (_) {
        // No Flutter binding, so nothing tells when the app comes back.
        _joinable = false;
      }
    }
    try {
      return await request();
    } finally {
      listener?.dispose();
      _joinable = true;
    }
  }
}

/// The backend a [Permission] calls: passes every call on to [_backend], and
/// shares the requests in progress.
///
/// Implements the interface rather than extending it, so that a method added
/// to [PermissionBackend] cannot be left out here.
final class SharingBackend implements PermissionBackend {
  /// Creates a backend in front of another one.
  const SharingBackend(this._backend);

  final PermissionBackend _backend;

  @override
  Future<RequestResult> request(Permission permission, Object? options) =>
      callsInProgress.share(
        permission,
        'request',
        options,
        (call) => call.ask(() => _backend.request(permission, options)),
      );

  @override
  Future<RequestResult> requestMore(Permission permission, Object? options) =>
      callsInProgress.share(
        permission,
        'requestMore',
        options,
        (call) => call.ask(() => _backend.requestMore(permission, options)),
      );

  @override
  Future<PermissionStatus> status(Permission permission) =>
      _backend.status(permission);

  @override
  Future<ServiceStatus> serviceStatus(Permission permission) =>
      _backend.serviceStatus(permission);

  @override
  Future<PermissionStatus> openSettings(
    Permission permission,
    Object? options,
  ) => _backend.openSettings(permission, options);

  @override
  Stream<PermissionStatus> statusChanges(Permission permission) =>
      _backend.statusChanges(permission);

  @override
  Stream<ServiceStatus> serviceStatusChanges(Permission permission) =>
      _backend.serviceStatusChanges(permission);

  @override
  Future<bool> shouldShowRationale(Permission permission) =>
      _backend.shouldShowRationale(permission);

  @override
  Future<bool> openServiceSettings(Permission permission) =>
      _backend.openServiceSettings(permission);

  @override
  Future<ServiceEnableResult> requestServiceEnable(
    Permission permission,
    Object? options,
  ) => _backend.requestServiceEnable(permission, options);
}
