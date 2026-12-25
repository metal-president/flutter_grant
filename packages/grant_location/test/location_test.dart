import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_location/grant_location.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.location', () {
    expect(grant.location.name, 'location');
    expect(grant.location, same(grant.location));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.location, PermissionStatus.denied);
    expect(await grant.location.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.location,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.location.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.location.status(), PermissionStatus.granted);
  });

  test('service status goes through the installed backend', () async {
    fake.setServiceStatus(grant.location, ServiceStatus.disabled);
    expect(await grant.location.serviceStatus(), ServiceStatus.disabled);
  });

  test('requestPrecise at the same time asks once', () async {
    const result = RequestResult(
      PermissionStatus.limited,
      dialog: PromptDialog.shown,
    );
    fake.onRequestMore(grant.location, result);
    expect(
      await Future.wait([
        grant.location.requestPrecise(),
        grant.location.requestPrecise(),
      ]),
      [result, result],
    );
    expect(fake.callCount('requestMore', grant.location), 1);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.location.status(), PermissionStatus.unsupported);
  });
}
