import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_notification_policy/grant_notification_policy.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.notificationPolicy', () {
    expect(grant.notificationPolicy.name, 'notificationPolicy');
    expect(grant.notificationPolicy, same(grant.notificationPolicy));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.notificationPolicy, PermissionStatus.denied);
    expect(await grant.notificationPolicy.status(), PermissionStatus.denied);
    fake.onOpenSettings(grant.notificationPolicy, PermissionStatus.granted);
    expect(
      await grant.notificationPolicy.openSettings(),
      PermissionStatus.granted,
    );
    expect(await grant.notificationPolicy.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(
      await grant.notificationPolicy.status(),
      PermissionStatus.unsupported,
    );
  });
}
