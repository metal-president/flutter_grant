import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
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
  /// every caller. Nothing is kept once the call has ended. [permission] is
  /// null for the app's settings.
  Future<T> share<T>(
    Permission? permission,
    String method,
    Object? options,
    Future<T> Function(CallInProgress call) run,
  ) {
    // The permission itself, not its name: permissions with the same name can
    // ask for different things, such as other health data types.
    final key = (permission, method, options);
    final running = _calls[key];
    // The call whose callback makes this one and, as far as grant can tell,
    // waits for it. Not one whose callback has ended: what it left behind,
    // such as a timer, keeps the zone.
    final CallInProgress? outer = switch (Zone.current[_callbackOf]) {
      final _Callback callback
          when identical(callback.call._callback, callback) =>
        callback.call,
      _ => null,
    };
    // Each caller gets a future of its own: an error does not cross from one
    // error zone to another.
    final caller = Completer<T>();
    if (running != null && running._joinable) {
      if (outer != null && running._waitsForCall(outer)) {
        return Future.error(
          StateError(
            '$permission.$method() would wait for the callback it was called '
            'from, so neither would end. Return from the callback first.',
          ),
          StackTrace.current,
        );
      }
      running._debugWarnIfStuck('$permission.$method()');
      running._callers.add(caller);
      outer?._waitsFor.add(running);
    } else {
      final call = _calls[key] = CallInProgress._().._callers.add(caller);
      outer?._waitsFor.add(call);
      _run(key, call, run);
    }
    return caller.future;
  }

  Future<void> _run(
    Object key,
    CallInProgress call,
    Future<Object?> Function(CallInProgress call) run,
  ) async {
    final stopWatching = call._watchApp();
    void Function(Completer<Object?> caller) end;
    try {
      final result = await run(call);
      end = (caller) => caller.complete(result);
    } catch (error, stackTrace) {
      end = (caller) => caller.completeError(error, stackTrace);
    }
    stopWatching?.call();
    // A later call may have taken its place; see [CallInProgress].
    if (identical(_calls[key], call)) _calls.remove(key);
    call._callers.forEach(end);
  }
}

/// The zone value that holds the [_Callback] that runs.
final _callbackOf = Object();

/// A run of one of the app's callbacks for [call].
final class _Callback {
  _Callback(this.call);

  final CallInProgress call;
  final watch = Stopwatch()..start();
}

/// One call of [CallsInProgress].
///
/// Equal calls join it only while it is sure to end, or waits for the app's
/// own callback. Some calls to the system never end, and the calls after them
/// must not wait for them: they run on their own and take its place.
///
/// - A browser may leave a prompt that the user ignores without an answer, so
///   on the web no call joins while the browser is asked. The browser decides
///   what to show.
/// - iOS may show no dialog and report nothing to a request made in the
///   background. An app that comes back from there has its answer, or gets
///   none: from then on no call joins. An app that starts, or whose user
///   closes a system dialog, becomes active without coming from there.
/// - On iOS the settings can open beside the app. No call joins until the app
///   leaves the foreground: only then does coming back end the wait.
///
/// Android always answers: `GrantBridge` ends a request whose activity goes
/// away, and an app beside the settings loses the focus and gets it back.
final class CallInProgress {
  CallInProgress._();

  final _callers = <Completer<Object?>>[];

  /// Whether an equal call waits for this one.
  var _joinable = true;

  /// The callback of the app that runs now, if one does.
  _Callback? _callback;

  /// Whether it waits for the user to come back from the settings.
  var _inSettings = false;

  /// The calls made from the callback that runs now, which waits for them.
  final _waitsFor = <CallInProgress>{};

  static bool get _iOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Whether this call waits for [other], itself or through other calls.
  bool _waitsForCall(CallInProgress other, [Set<CallInProgress>? seen]) {
    if (identical(this, other)) return true;
    final visited = seen ?? {};
    return visited.add(this) &&
        _waitsFor.any((call) => call._waitsForCall(other, visited));
  }

  /// Runs [callback], one of the app's. A call made from it that would wait
  /// for this one throws, since neither would end.
  Future<T> callback<T>(Future<T> Function() callback) async {
    _joinable = true;
    final running = _callback = _Callback(this);
    try {
      return await runZoned(callback, zoneValues: {_callbackOf: running});
    } finally {
      _callback = null;
      _waitsFor.clear();
    }
  }

  /// Runs [request], which waits for the user to answer the system.
  Future<T> ask<T>(Future<T> Function() request) async {
    if (kIsWeb) _joinable = false;
    try {
      return await request();
    } finally {
      _joinable = true;
    }
  }

  /// Runs [open], which opens the settings and waits for the user to come
  /// back.
  Future<T> openSettings<T>(Future<T> Function() open) {
    _inSettings = true;
    if (_iOS) _joinable = false;
    return open();
  }

  /// On iOS, stops equal calls from joining once the app comes back from the
  /// background while this one waits for the system, and lets them join once
  /// the app has left for the settings. Returns what ends the watch.
  void Function()? _watchApp() {
    if (!_iOS) return null;
    void left() {
      if (_inSettings) _joinable = true;
    }

    try {
      return AppLifecycleListener(
        onInactive: left,
        // Without onInactive if the app was inactive already, as while
        // Control Center is open.
        onHide: left,
        onShow: () {
          if (_callback == null && !_inSettings) _joinable = false;
        },
      ).dispose;
    } catch (_) {
      // No Flutter binding, so nothing tells when the app comes back.
      _joinable = false;
      return null;
    }
  }

  /// Tells the developer why [call] does not go on, when it joins this one
  /// while a callback has been running for longer than a double tap takes.
  void _debugWarnIfStuck(String call) {
    assert(() {
      final open = _callback?.watch.elapsed;
      if (open == null || open < const Duration(seconds: 1)) return true;
      debugPrint(
        'grant: $call waits for the explain or openSettings callback of an '
        'earlier call, which has been running for ${open.inSeconds} s. If '
        'its dialog is no longer open, the callback never completed; if this '
        'call comes from a button of that dialog, close the dialog first.',
      );
      return true;
    }());
  }
}

/// The backend a [Permission] calls: passes every call on to [_backend], and
/// shares the requests and the openings of the settings in progress.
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
  ) => callsInProgress.share(
    permission,
    'openSettings',
    options,
    (call) =>
        call.openSettings(() => _backend.openSettings(permission, options)),
  );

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
      callsInProgress.share(
        permission,
        'openServiceSettings',
        null,
        (call) =>
            call.openSettings(() => _backend.openServiceSettings(permission)),
      );

  @override
  Future<ServiceEnableResult> requestServiceEnable(
    Permission permission,
    Object? options,
  ) => callsInProgress.share(
    permission,
    'requestServiceEnable',
    options,
    (call) =>
        call.ask(() => _backend.requestServiceEnable(permission, options)),
  );
}
