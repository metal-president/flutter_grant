import 'dart:async';

import 'package:flutter/widgets.dart';

/// Runs [open], which opens a screen outside the app, and completes once the
/// app is back in the foreground. Completes right away with false if [open]
/// returns false (nothing was opened).
///
/// An [open] that returns false after the app has left did not open the screen
/// itself, but one is in front of the app: iOS does not open the settings a
/// second time while they open for an earlier call.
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
    if (!await open() && !left) return false;
    await back.future;
    return true;
  } finally {
    listener.dispose();
  }
}
