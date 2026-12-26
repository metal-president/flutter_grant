import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_platform.dart';

void main() {
  testWidgets('completes once the app is back', (tester) async {
    var done = false;
    final future = openAndWaitForReturn(() async => true)
      ..then((v) => done = v);
    await tester.pump();
    expect(done, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(done, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(await future, isTrue);
  });

  testWidgets('waits when another call opened the screen', (tester) async {
    // iOS answers the second of two calls with false, once the settings that
    // the first one opened are in front of the app.
    final answer = Completer<bool>();
    var ended = false;
    final future = openAndWaitForReturn(() => answer.future)
      ..whenComplete(() => ended = true).ignore();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    answer.complete(false);
    await tester.pump();
    expect(ended, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(await future, isTrue);
  });

  testWidgets('returns false at once when nothing opened', (tester) async {
    expect(await openAndWaitForReturn(() async => false), isFalse);
  });
}
