import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_bluetooth/grant_bluetooth.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.bluetooth', () {
    expect(grant.bluetooth.name, 'bluetooth');
    expect(grant.bluetooth, same(grant.bluetooth));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.bluetooth, PermissionStatus.denied);
    expect(await grant.bluetooth.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.bluetooth,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.bluetooth.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.bluetooth.status(), PermissionStatus.granted);
  });

  test('service status goes through the installed backend', () async {
    fake.setServiceStatus(grant.bluetooth, ServiceStatus.disabled);
    expect(await grant.bluetooth.serviceStatus(), ServiceStatus.disabled);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.bluetooth.status(), PermissionStatus.unsupported);
  });
}
