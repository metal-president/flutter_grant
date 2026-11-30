import 'dart:async';

import 'package:flutter/widgets.dart';

/// A stream of the values [read] returns, emitted when they change.
///
/// [read] runs again each time the app comes back to the foreground, and
/// whenever [triggers] emits (for example, a system broadcast or an OS
/// callback). With [emitFirst], the current value is emitted first.
/// A failed read is passed on as an error, and the next value read is
/// emitted even if it equals the one before the error. Listening starts the
/// work; cancelling stops it.
Stream<T> watchChanges<T>(
  Future<T> Function() read, {
  Stream<void> Function()? triggers,
  bool emitFirst = false,
}) {
  late StreamController<T> controller;
  AppLifecycleListener? lifecycle;
  StreamSubscription<void>? subscription;
  T? last;
  var hasLast = false;
  var failed = false;
  var reading = false;
  var again = false;
  var cancelled = false;

  Future<void> check({bool initial = false}) async {
    if (reading) {
      again = true;
      return;
    }
    reading = true;
    try {
      do {
        again = false;
        final value = await read();
        if (cancelled || controller.isClosed) return;
        if (!hasLast) {
          hasLast = true;
          last = value;
          if ((initial && emitFirst) || failed) controller.add(value);
          failed = false;
        } else if (value != last) {
          last = value;
          controller.add(value);
        }
      } while (again);
    } catch (error, stack) {
      if (cancelled) return;
      hasLast = false;
      failed = true;
      if (!controller.isClosed) controller.addError(error, stack);
    } finally {
      reading = false;
    }
    // A failed read ends the loop early: run the read that a trigger asked
    // for meanwhile.
    if (again && !cancelled && !controller.isClosed) await check();
  }

  controller = StreamController<T>(
    onListen: () {
      WidgetsFlutterBinding.ensureInitialized();
      lifecycle = AppLifecycleListener(onResume: check);
      subscription = triggers?.call().listen((_) => check());
      check(initial: true);
    },
    onCancel: () async {
      cancelled = true;
      lifecycle?.dispose();
      lifecycle = null;
      await subscription?.cancel();
      subscription = null;
    },
  );
  return controller.stream;
}
