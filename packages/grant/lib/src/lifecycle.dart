import 'dart:async';

import 'package:flutter/widgets.dart';

/// Runs [open], which opens a screen outside the app, and completes once the
/// app is back in the foreground. Completes right away with false if [open]
/// returns false (nothing was opened).
///
/// Start listening before opening, so a fast return is not missed.
Future<bool> openAndWaitForReturn(Future<bool> Function() open) async {
  WidgetsFlutterBinding.ensureInitialized();
  final back = Completer<void>();
  var left = false;
  final listener = AppLifecycleListener(
    onStateChange: (state) {
      switch (state) {
        case AppLifecycleState.inactive:
        case AppLifecycleState.hidden:
        case AppLifecycleState.paused:
          left = true;
        case AppLifecycleState.resumed:
          if (left && !back.isCompleted) back.complete();
        case AppLifecycleState.detached:
          break;
      }
    },
  );
  try {
    if (!await open()) return false;
    await back.future;
    return true;
  } finally {
    listener.dispose();
  }
}
