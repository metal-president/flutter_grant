import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_full_screen_intent/grant_full_screen_intent.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.fullScreenIntent', () {
    expect(grant.fullScreenIntent.name, 'fullScreenIntent');
    expect(grant.fullScreenIntent, same(grant.fullScreenIntent));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.fullScreenIntent, PermissionStatus.denied);
    expect(await grant.fullScreenIntent.status(), PermissionStatus.denied);
    fake.onOpenSettings(grant.fullScreenIntent, PermissionStatus.granted);
    expect(
      await grant.fullScreenIntent.openSettings(),
      PermissionStatus.granted,
    );
    expect(await grant.fullScreenIntent.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.fullScreenIntent.status(), PermissionStatus.unsupported);
  });
}
