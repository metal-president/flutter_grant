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

final class _Settings extends SettingsPermission {
  const _Settings() : super('settings');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

const requestable = _Requestable();
const settings = _Settings();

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

  test('toString names the getter', () {
    expect(requestable.toString(), 'grant.requestable');
  });
}
