import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_location_always/grant_location_always.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.locationAlways', () {
    expect(grant.locationAlways.name, 'locationAlways');
    expect(grant.locationAlways, same(grant.locationAlways));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.locationAlways, PermissionStatus.denied);
    expect(await grant.locationAlways.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.locationAlways,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.locationAlways.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.locationAlways.status(), PermissionStatus.granted);
  });

  test('service status goes through the installed backend', () async {
    fake.setServiceStatus(grant.locationAlways, ServiceStatus.disabled);
    expect(await grant.locationAlways.serviceStatus(), ServiceStatus.disabled);
  });

  test('re-exports grant_location', () {
    expect(grant.location.name, 'location');
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.locationAlways.status(), PermissionStatus.unsupported);
  });
}
