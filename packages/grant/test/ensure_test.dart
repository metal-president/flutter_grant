import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/testing.dart';

final class _Requestable extends RequestablePermission {
  const _Requestable() : super('requestable');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

final class _WithScreen extends RequestablePermission
    with SettingsScreenPermission {
  const _WithScreen() : super('withScreen');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

final class _Raises extends RequestablePermission {
  const _Raises() : super('raises');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();

  @override
  bool get raisesLimited => true;
}

final class _Settings extends SettingsPermission {
  const _Settings() : super('settings');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

const requestable = _Requestable();
const withScreen = _WithScreen();
const raises = _Raises();
const settings = _Settings();

/// Records the zone of each request.
final class _ZoneFake extends FakeGrant {
  _ZoneFake(this.zones);

  final List<Zone> zones;

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    zones.add(Zone.current);
    return const RequestResult(PermissionStatus.granted);
  }
}

/// Settings that never come back: they opened beside the app, which stayed in
/// the foreground.
final class _SettingsBeside extends FakeGrant {
  int opened = 0;

  @override
  Future<bool> openAppSettings() {
    opened++;
    return Completer<bool>().future;
  }
}

/// The states of an app that leaves for another one and comes back.
const _awayAndBack = [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
];

/// Settings that wait for the app to come back, as the native ones do.
final class _SettingsOutside extends FakeGrant {
  @override
  Future<bool> openAppSettings() => openAndWaitForReturn(super.openAppSettings);
}

const _deniedNotShown = RequestResult(
  PermissionStatus.denied,
  dialog: PromptDialog.notShown,
);

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  for (final status in [
    PermissionStatus.granted,
    PermissionStatus.limited,
    PermissionStatus.provisional,
    PermissionStatus.restricted,
    PermissionStatus.unsupported,
  ]) {
    test('returns $status without asking', () async {
      fake.setStatus(requestable, status);
      final result = await requestable.ensure(
        explain: (_) => fail('explained'),
        openSettings: (_) => fail('offered the settings'),
      );
      expect(result, status);
      expect(fake.calls.map((c) => c.method), ['status']);
    });
  }

  test(
    'asks to raise limited access where it can, without explaining',
    () async {
      fake
        ..setStatus(raises, PermissionStatus.limited)
        ..onRequest(
          raises,
          const RequestResult(
            PermissionStatus.granted,
            dialog: PromptDialog.shown,
          ),
        );
      final result = await raises.ensure(
        explain: (_) => fail('explained'),
        openSettings: (_) => fail('offered the settings'),
      );
      expect(result, PermissionStatus.granted);
      expect(fake.requestCount(raises), 1);
    },
  );

  test('returns limited access that the system no longer raises', () async {
    fake
      ..setStatus(raises, PermissionStatus.limited)
      ..onRequest(
        raises,
        const RequestResult(
          PermissionStatus.limited,
          dialog: PromptDialog.notShown,
        ),
      );
    final result = await raises.ensure(
      openSettings: (_) => fail('offered the settings'),
    );
    expect(result, PermissionStatus.limited);
    expect(fake.requestCount(raises), 1);
  });

  for (final status in [
    PermissionStatus.granted,
    PermissionStatus.restricted,
    PermissionStatus.unsupported,
  ]) {
    test('returns $status at once even where limited is raised', () async {
      fake.setStatus(raises, status);
      expect(await raises.ensure(), status);
      expect(fake.calls.map((c) => c.method), ['status']);
    });
  }

  test('explains the first time, then asks', () async {
    fake
      ..setStatus(requestable, PermissionStatus.notDetermined)
      ..onRequest(requestable, const RequestResult(PermissionStatus.granted));
    final reasons = <ExplainReason>[];
    final result = await requestable.ensure(
      explain: (reason) async {
        reasons.add(reason);
        return true;
      },
    );
    expect(result, PermissionStatus.granted);
    expect(reasons, [ExplainReason.firstTime]);
    expect(fake.requestCount(requestable), 1);
  });

  test('does not ask when the app stops at the explanation', () async {
    fake.setStatus(requestable, PermissionStatus.notDetermined);
    final result = await requestable.ensure(explain: (_) async => false);
    expect(result, PermissionStatus.notDetermined);
    expect(fake.requestCount(requestable), 0);
  });

  test('explains after a denial when Android suggests it', () async {
    fake
      ..setStatus(requestable, PermissionStatus.denied)
      ..setShouldShowRationale(requestable, true)
      ..onRequest(
        requestable,
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
    final reasons = <ExplainReason>[];
    final result = await requestable.ensure(
      explain: (reason) async {
        reasons.add(reason);
        return true;
      },
    );
    expect(result, PermissionStatus.granted);
    expect(reasons, [ExplainReason.afterDenial]);
  });

  test('does not explain a denial without a rationale', () async {
    fake
      ..setStatus(requestable, PermissionStatus.denied)
      ..onRequest(requestable, _deniedNotShown);
    final result = await requestable.ensure(explain: (_) => fail('explained'));
    expect(result, PermissionStatus.denied);
    expect(fake.requestCount(requestable), 1);
  });

  test('does not offer the settings after a shown dialog', () async {
    fake
      ..setStatus(requestable, PermissionStatus.notDetermined)
      ..onRequest(
        requestable,
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.shown,
        ),
      );
    final result = await requestable.ensure(
      openSettings: (_) => fail('offered the settings'),
    );
    expect(result, PermissionStatus.denied);
  });

  test('opens the app settings and reads the state again', () async {
    fake
      ..setStatus(requestable, PermissionStatus.denied)
      ..onRequest(requestable, _deniedNotShown)
      ..statusAfterAppSettings[requestable] = PermissionStatus.granted;
    bool? offered;
    final result = await requestable.ensure(
      openSettings: (canOpen) async {
        offered = canOpen;
        return true;
      },
    );
    expect(offered, isTrue);
    expect(result, PermissionStatus.granted);
    expect(fake.callCount('openAppSettings'), 1);
  });

  test('leaves the settings closed when the app declines', () async {
    fake
      ..setStatus(requestable, PermissionStatus.denied)
      ..onRequest(requestable, _deniedNotShown);
    final result = await requestable.ensure(openSettings: (_) async => false);
    expect(result, PermissionStatus.denied);
    expect(fake.callCount('openAppSettings'), 0);
  });

  test("opens the permission's own settings screen if it has one", () async {
    fake
      ..setStatus(withScreen, PermissionStatus.denied)
      ..onRequest(withScreen, _deniedNotShown)
      ..onOpenSettings(withScreen, PermissionStatus.granted);
    final result = await withScreen.ensure(openSettings: (_) async => true);
    expect(result, PermissionStatus.granted);
    expect(fake.callCount('openSettings', withScreen), 1);
    expect(fake.callCount('openAppSettings'), 0);
  });

  group('calls at the same time', () {
    const deniedShown = RequestResult(
      PermissionStatus.denied,
      dialog: PromptDialog.shown,
    );

    test('explain and ask once', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, deniedShown);
      var explained = 0;
      final results = await Future.wait([
        requestable.ensure(
          explain: (_) async {
            explained++;
            return true;
          },
        ),
        requestable.ensure(explain: (_) => fail('explained again')),
      ]);
      expect(results, [PermissionStatus.denied, PermissionStatus.denied]);
      expect(explained, 1);
      expect(fake.requestCount(requestable), 1);
    });

    test('while the explanation is open join it', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, deniedShown);
      final explaining = Completer<bool>();
      final first = requestable.ensure(explain: (_) => explaining.future);
      await pumpEventQueue();
      final second = requestable.ensure(
        explain: (_) => fail('explained again'),
      );
      await pumpEventQueue();
      expect(fake.requestCount(requestable), 0);
      explaining.complete(true);
      expect(await Future.wait([first, second]), [
        PermissionStatus.denied,
        PermissionStatus.denied,
      ]);
      expect(fake.requestCount(requestable), 1);
    });

    test('offer and open the settings once', () async {
      fake
        ..setStatus(requestable, PermissionStatus.denied)
        ..onRequest(requestable, _deniedNotShown)
        ..statusAfterAppSettings[requestable] = PermissionStatus.granted;
      var offered = 0;
      Future<bool> offer(bool canOpen) async {
        offered++;
        return true;
      }

      final results = await Future.wait([
        requestable.ensure(openSettings: offer),
        requestable.ensure(openSettings: offer),
      ]);
      expect(results, [PermissionStatus.granted, PermissionStatus.granted]);
      expect(offered, 1);
      expect(fake.callCount('openAppSettings'), 1);
    });

    test('share a request that is in progress', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, deniedShown);
      await Future.wait([requestable.ensure(), requestable.request()]);
      expect(fake.requestCount(requestable), 1);
    });

    test('run on their own once the last one ended', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, deniedShown);
      await Future.wait([requestable.ensure(), requestable.ensure()]);
      await requestable.ensure();
      expect(fake.requestCount(requestable), 2);
    });

    test('get the error of the callback, and the next one runs', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, deniedShown);
      final first = requestable.ensure(explain: (_) => throw StateError('no'));
      final second = requestable.ensure();
      await expectLater(first, throwsStateError);
      await expectLater(second, throwsStateError);
      expect(await requestable.ensure(), PermissionStatus.denied);
    });

    test('of different permissions do not wait for each other', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..setStatus(withScreen, PermissionStatus.granted);
      final explaining = Completer<bool>();
      final first = requestable.ensure(explain: (_) => explaining.future);
      expect(await withScreen.ensure(), PermissionStatus.granted);
      explaining.complete(false);
      expect(await first, PermissionStatus.notDetermined);
    });
  });

  test('settings beside the app on iOS do not block the next call', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final beside = _SettingsBeside()
      ..setStatus(requestable, PermissionStatus.denied)
      ..onRequest(requestable, _deniedNotShown);
    GrantTesting.install(beside);
    requestable.ensure(openSettings: (_) async => true).ignore();
    await pumpEventQueue();
    expect(beside.opened, 1);
    requestable.ensure(openSettings: (_) async => true).ignore();
    await pumpEventQueue();
    expect(beside.opened, 2);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    test('coming back from the settings offers them once '
        'on ${platform.name}', () async {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      GrantTesting.install(
        _SettingsOutside()
          ..setStatus(requestable, PermissionStatus.denied)
          ..onRequest(requestable, _deniedNotShown),
      );
      var offered = 0;
      Future<PermissionStatus> ensure() => requestable.ensure(
        openSettings: (_) async {
          offered++;
          return true;
        },
      );
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final first = ensure();
      await pumpEventQueue();
      expect(offered, 1);

      // An app that calls ensure() each time it comes back.
      late Future<PermissionStatus> second;
      final app = AppLifecycleListener(onResume: () => second = ensure());
      addTearDown(app.dispose);
      _awayAndBack.forEach(binding.handleAppLifecycleStateChanged);
      expect(await Future.wait([first, second]), [
        PermissionStatus.denied,
        PermissionStatus.denied,
      ]);
      expect(offered, 1);
    });
  }

  test('settings opened from an inactive app open once on iOS', () async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final outside = _SettingsOutside();
    GrantTesting.install(outside);
    // As while Control Center is open.
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    final first = grant.openAppSettings();

    // An app that opens them each time it comes back.
    late Future<bool> second;
    final app = AppLifecycleListener(
      onResume: () => second = grant.openAppSettings(),
    );
    addTearDown(app.dispose);
    _awayAndBack.skip(1).forEach(binding.handleAppLifecycleStateChanged);
    await pumpEventQueue();
    expect(outside.callCount('openAppSettings'), 1);
    expect(await Future.wait([first, second]), [true, true]);
  });

  group('while the explanation is open', () {
    test('leaving the app on iOS does not explain again', () async {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      fake.setStatus(requestable, PermissionStatus.notDetermined);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final answer = Completer<bool>();
      final first = requestable.ensure(explain: (_) => answer.future);
      await pumpEventQueue();
      _awayAndBack.forEach(binding.handleAppLifecycleStateChanged);
      final second = requestable.ensure(
        explain: (_) => fail('explained again'),
      );
      await pumpEventQueue();
      answer.complete(false);
      expect(await Future.wait([first, second]), [
        PermissionStatus.notDetermined,
        PermissionStatus.notDetermined,
      ]);
    });

    test('a permission allowed meanwhile is not asked for', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, const RequestResult(PermissionStatus.granted));
      final result = await requestable.ensure(
        explain: (_) async {
          await requestable.request();
          return true;
        },
      );
      expect(result, PermissionStatus.granted);
      expect(fake.requestCount(requestable), 1);
    });

    test('access that is limited meanwhile is raised where it can', () async {
      fake
        ..setStatus(raises, PermissionStatus.notDetermined)
        ..onRequest(raises, const RequestResult(PermissionStatus.granted));
      final result = await raises.ensure(
        explain: (_) async {
          fake.setStatus(raises, PermissionStatus.limited);
          return true;
        },
      );
      expect(result, PermissionStatus.granted);
      expect(fake.requestCount(raises), 1);
    });

    test('a change is returned when the app stops there', () async {
      fake.setStatus(requestable, PermissionStatus.notDetermined);
      final result = await requestable.ensure(
        explain: (_) async {
          fake.setStatus(requestable, PermissionStatus.granted);
          return false;
        },
      );
      expect(result, PermissionStatus.granted);
    });

    test('ensure of the same permission from a callback throws', () async {
      fake
        ..setStatus(requestable, PermissionStatus.denied)
        ..setShouldShowRationale(requestable, true)
        ..onRequest(requestable, _deniedNotShown);
      await expectLater(
        requestable.ensure(
          explain: (_) async => (await requestable.ensure()).isUsable,
        ),
        throwsStateError,
      );
      await expectLater(
        requestable.ensure(
          openSettings: (_) async => (await requestable.ensure()).isUsable,
        ),
        throwsStateError,
      );
      // Nothing stays in progress.
      expect(await requestable.ensure(), PermissionStatus.denied);
    });

    test('only the callbacks run in a zone of their own', () async {
      // Flutter reports a zone mismatch when its binding starts in one zone
      // and runApp is called in another.
      final zones = <Zone>[];
      final zoned = _ZoneFake(zones)
        ..setStatus(requestable, PermissionStatus.notDetermined);
      GrantTesting.install(zoned);
      Zone? callback;
      await requestable.ensure(
        explain: (_) async {
          callback = Zone.current;
          return true;
        },
      );
      expect(zones, everyElement(same(Zone.current)));
      expect(zones, isNotEmpty);
      expect(callback, isNot(same(Zone.current)));
    });

    test('work a callback left behind joins the call it came from', () async {
      fake
        ..setStatus(requestable, PermissionStatus.denied)
        ..setShouldShowRationale(requestable, true)
        ..onRequest(requestable, _deniedNotShown);
      final offered = Completer<void>();
      final offer = Completer<bool>();
      late Future<PermissionStatus> later;
      final first = requestable.ensure(
        explain: (_) async {
          later = offered.future.then((_) => requestable.ensure());
          return true;
        },
        openSettings: (_) {
          offered.complete();
          return offer.future;
        },
      );
      await offered.future;
      await pumpEventQueue();
      offer.complete(false);
      expect(await Future.wait([first, later]), [
        PermissionStatus.denied,
        PermissionStatus.denied,
      ]);
      expect(fake.requestCount(requestable), 1);
    });

    test('permissions whose callbacks wait for each other throw', () async {
      for (final p in [requestable, withScreen]) {
        fake
          ..setStatus(p, PermissionStatus.notDetermined)
          ..onRequest(p, const RequestResult(PermissionStatus.granted));
      }
      final first = requestable.ensure(
        explain: (_) async => (await withScreen.ensure()).isUsable,
      );
      final second = withScreen.ensure(
        explain: (_) async => (await requestable.ensure()).isUsable,
      );
      await Future.wait([
        expectLater(first, throwsStateError),
        expectLater(second, throwsStateError),
      ]);
      expect(await requestable.ensure(), PermissionStatus.granted);
    });

    test('a call that joins a stuck callback is reported', () async {
      fake.setStatus(requestable, PermissionStatus.notDetermined);
      final messages = <String?>[];
      final print = debugPrint;
      debugPrint = (message, {wrapWidth}) => messages.add(message);
      addTearDown(() => debugPrint = print);
      final stuck = Completer<bool>();
      final first = requestable.ensure(explain: (_) => stuck.future);
      await pumpEventQueue();
      final tap = requestable.ensure();
      expect(messages, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      final later = requestable.ensure();
      expect(messages.single, contains('grant.requestable.ensure() waits'));
      stuck.complete(false);
      await Future.wait([first, tap, later]);
    });

    test('ensure of another permission from a callback runs', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, const RequestResult(PermissionStatus.granted))
        ..setStatus(withScreen, PermissionStatus.granted);
      final result = await requestable.ensure(
        explain: (_) async => (await withScreen.ensure()).isUsable,
      );
      expect(result, PermissionStatus.granted);
    });

    test('work a callback left behind can call ensure later', () async {
      fake
        ..setStatus(requestable, PermissionStatus.notDetermined)
        ..onRequest(requestable, const RequestResult(PermissionStatus.granted));
      final ended = Completer<void>();
      late Future<PermissionStatus> later;
      await requestable.ensure(
        explain: (_) async {
          later = ended.future.then((_) => requestable.ensure());
          return true;
        },
      );
      ended.complete();
      expect(await later, PermissionStatus.granted);
    });
  });

  group('settings-only permission', () {
    for (final status in [
      PermissionStatus.granted,
      PermissionStatus.restricted,
      PermissionStatus.unsupported,
    ]) {
      test('returns $status without opening the screen', () async {
        fake.setStatus(settings, status);
        final result = await settings.ensure(explain: () => fail('explained'));
        expect(result, status);
        expect(fake.calls.map((c) => c.method), ['status']);
      });
    }

    test('explains, then opens the screen and returns the state', () async {
      fake
        ..setStatus(settings, PermissionStatus.denied)
        ..onOpenSettings(settings, PermissionStatus.granted);
      var explained = 0;
      final result = await settings.ensure(
        explain: () async {
          explained++;
          return true;
        },
      );
      expect(result, PermissionStatus.granted);
      expect(explained, 1);
      expect(fake.callCount('openSettings', settings), 1);
    });

    test(
      'does not open the screen when the app stops at the explanation',
      () async {
        fake.setStatus(settings, PermissionStatus.denied);
        final result = await settings.ensure(explain: () async => false);
        expect(result, PermissionStatus.denied);
        expect(fake.callCount('openSettings', settings), 0);
      },
    );

    test('opens the screen right away without explain', () async {
      fake
        ..setStatus(settings, PermissionStatus.denied)
        ..onOpenSettings(settings, PermissionStatus.denied);
      final result = await settings.ensure();
      expect(result, PermissionStatus.denied);
      expect(fake.callCount('openSettings', settings), 1);
    });

    test('calls at the same time explain and open the screen once', () async {
      fake
        ..setStatus(settings, PermissionStatus.denied)
        ..onOpenSettings(settings, PermissionStatus.granted);
      var explained = 0;
      final results = await Future.wait([
        settings.ensure(
          explain: () async {
            explained++;
            return true;
          },
        ),
        settings.ensure(explain: () => fail('explained again')),
      ]);
      expect(results, [PermissionStatus.granted, PermissionStatus.granted]);
      expect(explained, 1);
      expect(fake.callCount('openSettings', settings), 1);
    });

    test('does not open the screen when allowed meanwhile', () async {
      fake.setStatus(settings, PermissionStatus.denied);
      final result = await settings.ensure(
        explain: () async {
          fake.setStatus(settings, PermissionStatus.granted);
          return true;
        },
      );
      expect(result, PermissionStatus.granted);
      expect(fake.callCount('openSettings', settings), 0);
    });

    test('ensure of the same permission from explain throws', () async {
      fake.setStatus(settings, PermissionStatus.denied);
      await expectLater(
        settings.ensure(
          explain: () async => (await settings.ensure()).isUsable,
        ),
        throwsStateError,
      );
    });
  });
}
