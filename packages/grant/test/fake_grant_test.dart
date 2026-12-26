import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/testing.dart';

final class _Requestable extends RequestablePermission
    with ServiceStatusPermission {
  const _Requestable() : super('requestable');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

/// A permission whose request takes options, as notifications does.
final class _WithOptions extends RequestablePermission {
  const _WithOptions() : super('withOptions');

  @override
  Future<RequestResult> request({String? option}) =>
      backend.request(this, option);

  Future<RequestResult> requestMore({String? option}) =>
      backend.requestMore(this, option);

  Future<ServiceEnableResult> requestServiceEnable({String? option}) =>
      backend.requestServiceEnable(this, option);

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

final class _Settings extends SettingsPermission {
  const _Settings() : super('settings');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

const requestable = _Requestable();
const withOptions = _WithOptions();
const settings = _Settings();

const _granted = RequestResult(
  PermissionStatus.granted,
  dialog: PromptDialog.shown,
);
const _denied = RequestResult(
  PermissionStatus.denied,
  dialog: PromptDialog.shown,
);

/// A fake whose requests wait until the test answers them, as the system
/// dialog does.
final class _SlowFake extends FakeGrant {
  final answers = <Completer<RequestResult>>[];

  Future<RequestResult> _ask() {
    final answer = Completer<RequestResult>();
    answers.add(answer);
    return answer.future;
  }

  @override
  Future<RequestResult> request(Permission permission, Object? options) =>
      _ask();

  @override
  Future<RequestResult> requestMore(Permission permission, Object? options) =>
      _ask();
}

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('status returns what was set', () async {
    fake.setStatus(requestable, PermissionStatus.restricted);
    expect(await requestable.status(), PermissionStatus.restricted);
  });

  test('a request returns its result and becomes the status', () async {
    fake
      ..setStatus(requestable, PermissionStatus.notDetermined)
      ..onRequest(
        requestable,
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.shown,
        ),
      );
    expect(
      await requestable.request(),
      const RequestResult(PermissionStatus.denied, dialog: PromptDialog.shown),
    );
    expect(await requestable.status(), PermissionStatus.denied);
    expect(fake.requestCount(requestable), 1);
  });

  test('onRequestWith sees the options', () async {
    Object? seen;
    fake.onRequestWith(requestable, (options) {
      seen = options;
      return const RequestResult(PermissionStatus.granted);
    });
    await requestable.request();
    expect(seen, isNull);
    expect(fake.calls.single.method, 'request');
  });

  test('service status and settings screens', () async {
    fake
      ..setServiceStatus(requestable, ServiceStatus.disabled)
      ..setStatus(settings, PermissionStatus.denied)
      ..onOpenSettings(settings, PermissionStatus.granted);
    expect(await requestable.serviceStatus(), ServiceStatus.disabled);
    expect(await settings.openSettings(), PermissionStatus.granted);
    expect(await settings.status(), PermissionStatus.granted);
    expect(fake.callCount('openSettings', settings), 1);
  });

  test('openSettings without a result returns the current status', () async {
    fake.setStatus(settings, PermissionStatus.denied);
    expect(await settings.openSettings(), PermissionStatus.denied);
  });

  test('openAppSettings applies the statuses set for it', () async {
    fake
      ..setStatus(requestable, PermissionStatus.denied)
      ..statusAfterAppSettings[requestable] = PermissionStatus.granted;
    expect(await grant.openAppSettings(), isTrue);
    expect(await requestable.status(), PermissionStatus.granted);

    fake
      ..openAppSettingsResult = false
      ..setStatus(requestable, PermissionStatus.denied);
    expect(await grant.openAppSettings(), isFalse);
    expect(await requestable.status(), PermissionStatus.denied);
    expect(fake.callCount('openAppSettings'), 2);
  });

  test('a permission that was not set up fails clearly', () {
    expect(requestable.status(), throwsStateError);
    expect(requestable.request(), throwsStateError);
    expect(requestable.serviceStatus(), throwsStateError);
  });

  test('clearCalls forgets the calls', () async {
    fake.setStatus(requestable, PermissionStatus.granted);
    await requestable.status();
    fake.clearCalls();
    expect(fake.calls, isEmpty);
  });

  test('reset goes back to the real backends', () async {
    GrantTesting.reset();
    expect(await requestable.status(), PermissionStatus.unsupported);
    expect(
      await requestable.request(),
      const RequestResult(
        PermissionStatus.unsupported,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(await requestable.serviceStatus(), ServiceStatus.unsupported);
    expect(await settings.openSettings(), PermissionStatus.unsupported);
  });

  group('requests at the same time', () {
    test('ask once and return the same result', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, _denied);
      final results = await Future.wait([
        requestable.request(),
        requestable.request(),
      ]);
      expect(results, [_denied, _denied]);
      expect(fake.requestCount(requestable), 1);
    });

    test('a request after the last one ended asks again', () async {
      fake.onRequest(requestable, _denied);
      await Future.wait([requestable.request(), requestable.request()]);
      await requestable.request();
      expect(fake.requestCount(requestable), 2);
    });

    test('a request made as soon as the last one ended asks again', () async {
      fake.onRequest(requestable, _denied);
      await requestable.request().then((_) => requestable.request());
      expect(fake.requestCount(requestable), 2);
    });

    test('an error reaches every caller, and the next one asks', () async {
      final error = StateError('failed');
      fake.onRequestWith(requestable, (_) => throw error);
      final first = requestable.request();
      final second = requestable.request();
      await expectLater(first, throwsA(same(error)));
      await expectLater(second, throwsA(same(error)));
      expect(fake.requestCount(requestable), 1);

      fake.onRequest(requestable, _granted);
      expect(await requestable.request(), _granted);
      expect(fake.requestCount(requestable), 2);
    });

    test('an error reaches a caller in another error zone', () async {
      final slow = _SlowFake();
      GrantTesting.install(slow);
      final first = requestable.request();
      Object? caught;
      final done = Completer<void>();
      runZonedGuarded(() async {
        try {
          await requestable.request();
        } catch (error) {
          caught = error;
        }
        done.complete();
      }, (_, _) => fail('unhandled'));
      slow.answers.single.completeError(StateError('failed'));
      await expectLater(first, throwsStateError);
      await done.future;
      expect(caught, isStateError);
    });

    test('are shared only with the same options', () async {
      fake.onRequestWith(withOptions, (_) => _granted);
      await Future.wait([
        withOptions.request(option: 'a'),
        withOptions.request(option: 'b'),
        withOptions.request(option: 'a'),
        withOptions.request(),
      ]);
      expect(fake.calls.map((c) => c.options), ['a', 'b', null]);
    });

    test('of different permissions are not shared', () async {
      fake
        ..onRequest(requestable, _denied)
        ..onRequest(withOptions, _granted);
      expect(
        await Future.wait([requestable.request(), withOptions.request()]),
        [_denied, _granted],
      );
    });

    test('for more of a permission ask once', () async {
      fake
        ..onRequestMore(withOptions, _granted)
        ..onRequest(withOptions, _denied);
      expect(
        await Future.wait([
          withOptions.requestMore(),
          withOptions.requestMore(),
          withOptions.requestMore(option: 'a'),
          withOptions.request(),
        ]),
        [_granted, _granted, _granted, _denied],
      );
      expect(fake.callCount('requestMore', withOptions), 2);
      expect(fake.requestCount(withOptions), 1);
    });

    test('to turn a feature on ask once', () async {
      fake
        ..setServiceStatus(withOptions, ServiceStatus.disabled)
        ..onRequestServiceEnable(withOptions, ServiceEnableResult.declined);
      expect(
        await Future.wait([
          withOptions.requestServiceEnable(),
          withOptions.requestServiceEnable(),
          withOptions.requestServiceEnable(option: 'a'),
        ]),
        everyElement(ServiceEnableResult.declined),
      );
      expect(fake.callCount('requestServiceEnable', withOptions), 2);
      // A call after the last one ended asks again.
      await withOptions.requestServiceEnable();
      expect(fake.callCount('requestServiceEnable', withOptions), 3);
    });

    test('to open the settings open them once', () async {
      fake
        ..setStatus(settings, PermissionStatus.denied)
        ..onOpenServiceSettings(requestable, true);
      expect(
        await Future.wait([settings.openSettings(), settings.openSettings()]),
        everyElement(PermissionStatus.denied),
      );
      expect(fake.callCount('openSettings', settings), 1);
      expect(
        await Future.wait([
          requestable.openServiceSettings(),
          requestable.openServiceSettings(),
          grant.openAppSettings(),
          grant.openAppSettings(),
        ]),
        everyElement(isTrue),
      );
      expect(fake.callCount('openServiceSettings', requestable), 1);
      expect(fake.callCount('openAppSettings'), 1);
      // A call after the last one ended opens them again.
      await settings.openSettings();
      await grant.openAppSettings();
      expect(fake.callCount('openSettings', settings), 2);
      expect(fake.callCount('openAppSettings'), 2);
    });

    test('do not wait for one that iOS never answers', () async {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final slow = _SlowFake()
        ..setStatus(requestable, PermissionStatus.notDetermined);
      GrantTesting.install(slow);

      // In the background iOS shows no dialog, and the request never ends.
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      requestable.request().ignore();
      requestable.request().ignore();
      requestable.ensure().ignore();
      await pumpEventQueue();
      expect(slow.answers, hasLength(1));

      // Back in the foreground, the next calls ask again, once.
      for (final state in const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      final results = [requestable.request(), requestable.request()];
      final status = requestable.ensure();
      await pumpEventQueue();
      expect(slow.answers, hasLength(2));

      // A late answer to the old request does not end the new one.
      slow.answers.first.complete(_denied);
      await pumpEventQueue();
      results.add(requestable.request());
      expect(slow.answers, hasLength(2));
      slow.answers.last.complete(_granted);
      expect(await Future.wait(results), [_granted, _granted, _granted]);
      expect(await status, PermissionStatus.granted);
    });

    test('join one that is open while the app starts on iOS', () async {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final slow = _SlowFake()
        ..setStatus(requestable, PermissionStatus.notDetermined);
      GrantTesting.install(slow);

      // The first screen asks before the app is active.
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final first = requestable.ensure();
      await pumpEventQueue();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      // The dialog makes it inactive, and another screen asks.
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final second = requestable.ensure(
        explain: (_) => fail('explained behind the dialog'),
      );
      await pumpEventQueue();
      expect(slow.answers, hasLength(1));

      // Closing the dialog can make the app active before the answer is there.
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final third = requestable.ensure(
        explain: (_) => fail('explained after the dialog'),
      );
      await pumpEventQueue();
      expect(slow.answers, hasLength(1));
      slow.answers.single.complete(_denied);
      expect(
        await Future.wait([first, second, third]),
        everyElement(PermissionStatus.denied),
      );
    });

    for (final (name, change) in [
      ('reset', GrantTesting.reset),
      ('install', () {}),
    ]) {
      test('left open do not reach the next test after $name', () async {
        final slow = _SlowFake();
        GrantTesting.install(slow);
        final open = requestable.request();
        change();

        // The next test.
        GrantTesting.install(fake);
        fake.onRequest(requestable, _granted);
        expect(await requestable.request(), _granted);
        expect(fake.requestCount(requestable), 1);

        // The old request ends while a new one runs: the new one stays shared.
        final next = _SlowFake();
        GrantTesting.install(next);
        final first = requestable.request();
        slow.answers.single.complete(_denied);
        expect(await open, _denied);
        final second = requestable.request();
        expect(next.answers, hasLength(1));
        next.answers.single.complete(_granted);
        expect(await Future.wait([first, second]), [_granted, _granted]);
      });
    }
  });

  test('toString names the getter', () {
    expect(requestable.toString(), 'grant.requestable');
  });
}
