import 'dart:async';

import 'package:flutter/widgets.dart';

/// A stream of the values [read] returns, emitted when they change.
///
/// [read] runs again each time the app comes back to the foreground, and
/// whenever [triggers] emits (for example, a system broadcast or an OS
/// callback). With [emitFirst], the current value is emitted first.
/// Listening starts the work; cancelling stops it.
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
  var reading = false;
  var again = false;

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
        if (controller.isClosed) return;
        if (!hasLast) {
          hasLast = true;
          last = value;
          if (initial && emitFirst) controller.add(value);
        } else if (value != last) {
          last = value;
          controller.add(value);
        }
      } while (again);
    } catch (error, stack) {
      if (!controller.isClosed) controller.addError(error, stack);
    } finally {
      reading = false;
    }
  }

  controller = StreamController<T>(
    onListen: () {
      WidgetsFlutterBinding.ensureInitialized();
      lifecycle = AppLifecycleListener(onResume: check);
      subscription = triggers?.call().listen((_) => check());
      check(initial: true);
    },
    onCancel: () async {
      lifecycle?.dispose();
      lifecycle = null;
      await subscription?.cancel();
      subscription = null;
    },
  );
  return controller.stream;
}
