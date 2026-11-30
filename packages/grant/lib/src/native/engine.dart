import 'dart:ui' show PlatformDispatcher;

import 'package:meta/meta.dart';

/// The Flutter engine of this isolate, or `null` in an isolate without one
/// (for example one started with `Isolate.spawn`).
int? get currentEngineId => PlatformDispatcher.instance.engineId;

final Set<Object> _cleaned = {};

/// Calls [stopEngine] with this isolate's engine the first time [key] is
/// used in this isolate, to stop the native watchers that a hot restart
/// left behind: a hot restart starts a new isolate on the same engine
/// without cancelling the old streams, and calling their callbacks would end
/// the app. Does nothing in an isolate without an engine.
///
/// [key] must be the same object on every call for the same watchers, such
/// as a static method tear-off: a new closure each time would stop the
/// watchers that are still in use.
void stopStaleWatchers(Object key, void Function(int engine) stopEngine) =>
    stopStaleWatchersOf(currentEngineId, key, stopEngine);

/// [stopStaleWatchers] for the engine [engine].
@visibleForTesting
void stopStaleWatchersOf(
  int? engine,
  Object key,
  void Function(int engine) stopEngine,
) {
  if (engine == null || !_cleaned.add(key)) return;
  stopEngine(engine);
}
