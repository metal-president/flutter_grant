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

  testWidgets('returns false at once when nothing opened', (tester) async {
    expect(await openAndWaitForReturn(() async => false), isFalse);
  });
}
