import 'package:flutter_test/flutter_test.dart';
import 'package:grant/src/native/engine.dart';

void main() {
  test('stops the stale watchers of the engine once per key', () {
    final stopped = <(String, int)>[];
    void stopA(int engine) => stopped.add(('a', engine));
    void stopB(int engine) => stopped.add(('b', engine));

    stopStaleWatchersOf(7, stopA, stopA);
    stopStaleWatchersOf(7, stopA, stopA);
    stopStaleWatchersOf(7, stopB, stopB);

    expect(stopped, [('a', 7), ('b', 7)]);
  });

  test('does nothing without an engine', () {
    var calls = 0;
    void stop(int engine) => calls++;

    stopStaleWatchersOf(null, stop, stop);

    expect(calls, 0);
  });
}
