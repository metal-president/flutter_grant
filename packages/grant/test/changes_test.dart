import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/src/changes.dart';
import 'package:grant/testing.dart';

final class _P extends RequestablePermission with ServiceStatusPermission {
  const _P() : super('p');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

const _p = _P();

void _resume(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  group('watchChanges', () {
    testWidgets('emits the first value and changes on resume', (tester) async {
      var value = 1;
      final seen = <int>[];
      final sub = watchChanges(
        () async => value,
        emitFirst: true,
      ).listen(seen.add);
      await tester.pump();
      expect(seen, [1]);

      _resume(tester);
      await tester.pump();
      expect(seen, [1], reason: 'unchanged values are not emitted');

      value = 2;
      _resume(tester);
      await tester.pump();
      expect(seen, [1, 2]);
      await sub.cancel();
    });

    test('without emitFirst only changes are emitted', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      var value = 'a';
      final seen = <String>[];
      final triggers = StreamController<void>.broadcast();
      final sub = watchChanges(
        () async => value,
        triggers: () => triggers.stream,
      ).listen(seen.add);
      await Future<void>.delayed(Duration.zero);
      expect(seen, isEmpty);

      value = 'b';
      triggers.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(seen, ['b']);
      await sub.cancel();
      expect(triggers.hasListener, isFalse);
    });

    test('errors are passed on', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final errors = <Object>[];
      final sub = watchChanges<int>(
        () async => throw StateError('x'),
        emitFirst: true,
      ).listen((_) {}, onError: errors.add);
      await Future<void>.delayed(Duration.zero);
      expect(errors.single, isA<StateError>());
      await sub.cancel();
    });

    test('a trigger during a failing read reads again', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final reads = <Completer<String>>[];
      final seen = <String>[];
      final errors = <Object>[];
      final triggers = StreamController<void>.broadcast();
      final sub = watchChanges(() {
        final read = Completer<String>();
        reads.add(read);
        return read.future;
      }, triggers: () => triggers.stream).listen(seen.add, onError: errors.add);
      await Future<void>.delayed(Duration.zero);
      reads.single.complete('a');
      await Future<void>.delayed(Duration.zero);

      triggers.add(null);
      await Future<void>.delayed(Duration.zero);
      triggers.add(null); // Arrives while the second read runs.
      await Future<void>.delayed(Duration.zero);
      reads[1].completeError(StateError('x'));
      await Future<void>.delayed(Duration.zero);
      expect(reads, hasLength(3));
      reads[2].complete('b');
      await Future<void>.delayed(Duration.zero);
      expect(errors, hasLength(1));
      expect(seen, ['b']);
      await sub.cancel();
    });

    test('a cancelled stream does not read again', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final reads = <Completer<String>>[];
      final triggers = StreamController<void>.broadcast();
      final sub = watchChanges(() {
        final read = Completer<String>();
        reads.add(read);
        return read.future;
      }, triggers: () => triggers.stream).listen((_) {}, onError: (_) {});
      await Future<void>.delayed(Duration.zero);
      triggers.add(null); // Arrives during the first read.
      await sub.cancel();
      reads.single.completeError(StateError('x'));
      await Future<void>.delayed(Duration.zero);
      expect(reads, hasLength(1));
    });

    test('the first value after an error is emitted', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      var fail = true;
      final seen = <String>[];
      final errors = <Object>[];
      final triggers = StreamController<void>.broadcast();
      final sub = watchChanges(() async {
        if (fail) throw StateError('x');
        return 'a';
      }, triggers: () => triggers.stream).listen(seen.add, onError: errors.add);
      await Future<void>.delayed(Duration.zero);
      expect(errors, hasLength(1));
      expect(seen, isEmpty);

      fail = false;
      triggers.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(seen, ['a']);

      triggers.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(seen, ['a']);
      await sub.cancel();
    });
  });

  group('FakeGrant', () {
    late FakeGrant fake;
    setUp(() => GrantTesting.install(fake = FakeGrant()));
    tearDown(GrantTesting.reset);

    test('statusChanges emits changes only', () async {
      fake.setStatus(_p, PermissionStatus.denied);
      final seen = <PermissionStatus>[];
      final sub = _p.statusChanges.listen(seen.add);
      fake
        ..emitStatus(_p, PermissionStatus.denied)
        ..emitStatus(_p, PermissionStatus.granted);
      await Future<void>.delayed(Duration.zero);
      expect(seen, [PermissionStatus.granted]);
      await sub.cancel();
    });

    test('a request result is emitted on statusChanges', () async {
      fake
        ..setStatus(_p, PermissionStatus.notDetermined)
        ..onRequest(_p, const RequestResult(PermissionStatus.granted));
      final next = _p.statusChanges.first;
      await _p.request();
      expect(await next, PermissionStatus.granted);
    });

    test('serviceStatusChanges starts with the current value', () async {
      fake.setServiceStatus(_p, ServiceStatus.enabled);
      final seen = <ServiceStatus>[];
      final sub = _p.serviceStatusChanges.listen(seen.add);
      await Future<void>.delayed(Duration.zero);
      fake.emitServiceStatus(_p, ServiceStatus.disabled);
      await Future<void>.delayed(Duration.zero);
      expect(seen, [ServiceStatus.enabled, ServiceStatus.disabled]);
      expect(await _p.serviceStatus(), ServiceStatus.disabled);
      await sub.cancel();
    });

    test('serviceStatusChanges without a status fails clearly', () {
      expect(_p.serviceStatusChanges.first, throwsStateError);
    });

    test('rationale, service settings and requestServiceEnable', () async {
      expect(await _p.shouldShowRationale(), isFalse);
      fake.setShouldShowRationale(_p, true);
      expect(await _p.shouldShowRationale(), isTrue);

      expect(await _p.openServiceSettings(), isFalse);
      fake.onOpenServiceSettings(_p, true);
      expect(await _p.openServiceSettings(), isTrue);

      expect(fake.requestServiceEnable(_p, null), throwsStateError);
      fake
        ..setServiceStatus(_p, ServiceStatus.disabled)
        ..onRequestServiceEnable(_p, ServiceEnableResult.declined);
      expect(
        await fake.requestServiceEnable(_p, null),
        ServiceEnableResult.declined,
      );
      expect(await _p.serviceStatus(), ServiceStatus.disabled);
      fake.onRequestServiceEnable(_p, ServiceEnableResult.enabled);
      expect(
        await fake.requestServiceEnable(_p, null),
        ServiceEnableResult.enabled,
      );
      expect(await _p.serviceStatus(), ServiceStatus.enabled);
    });

    test('requestMore', () async {
      expect(fake.requestMore(_p, null), throwsStateError);
      fake.onRequestMore(
        _p,
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      expect(
        (await fake.requestMore(_p, 'x')).status,
        PermissionStatus.granted,
      );
      expect(fake.calls.last.options, 'x');
      expect(fake.callCount('requestMore', _p), 2);
    });
  });

  group('real backends', () {
    test('defaults', () async {
      const backend = UnsupportedBackend();
      expect(await backend.shouldShowRationale(_p), isFalse);
      expect(await backend.openServiceSettings(_p), isFalse);
      expect(
        await backend.requestServiceEnable(_p, null),
        ServiceEnableResult.unsupported,
      );
      expect(
        (await backend.requestMore(_p, null)).status,
        PermissionStatus.unsupported,
      );
    });
  });

  group('Android', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    late FakeAndroidPlatform android;
    setUp(() => AndroidPermissions.platform = android = FakeAndroidPlatform());
    tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

    test('rationale covers the declared permissions', () async {
      final backend = AndroidPermissionBackend((_) => ['a', 'b']);
      android.declared = {'b'};
      expect(await backend.shouldShowRationale(_p), isFalse);
      android.rationale = {'b'};
      expect(await backend.shouldShowRationale(_p), isTrue);
      final none = AndroidPermissionBackend((_) => []);
      expect(await none.shouldShowRationale(_p), isFalse);
    });

    test('service changes follow the broadcast', () async {
      var on = true;
      final backend = AndroidPermissionBackend(
        (_) => const [],
        serviceStatusOf: () =>
            on ? ServiceStatus.enabled : ServiceStatus.disabled,
        serviceBroadcast: 'android.X',
        serviceSettings: 'android.settings.X',
      );
      final seen = <ServiceStatus>[];
      final sub = backend.serviceStatusChanges(_p).listen(seen.add);
      await Future<void>.delayed(Duration.zero);
      on = false;
      android.broadcast('android.X');
      await Future<void>.delayed(Duration.zero);
      expect(seen, [ServiceStatus.enabled, ServiceStatus.disabled]);
      await sub.cancel();

      expect(await backend.openServiceSettings(_p), isTrue);
      expect(android.opened, ['android.settings.X']);
      expect(
        await AndroidPermissionBackend((_) => const []).openServiceSettings(_p),
        isFalse,
      );

      // The app's page is no substitute for the feature's screen.
      android
        ..canOpen = false
        ..canOpenAppPage = true;
      expect(await backend.openServiceSettings(_p), isFalse);
    });
  });
}
