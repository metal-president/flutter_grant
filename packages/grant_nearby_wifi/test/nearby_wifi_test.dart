import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.nearbyWifi', () {
    expect(grant.nearbyWifi.name, 'nearbyWifi');
    expect(grant.nearbyWifi, same(grant.nearbyWifi));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.nearbyWifi, PermissionStatus.denied);
    expect(await grant.nearbyWifi.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.nearbyWifi,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.nearbyWifi.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.nearbyWifi.status(), PermissionStatus.granted);
  });

  test('service status goes through the installed backend', () async {
    fake.setServiceStatus(grant.nearbyWifi, ServiceStatus.disabled);
    expect(await grant.nearbyWifi.serviceStatus(), ServiceStatus.disabled);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.nearbyWifi.status(), PermissionStatus.unsupported);
  });
}
