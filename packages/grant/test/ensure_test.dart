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
  });
}
