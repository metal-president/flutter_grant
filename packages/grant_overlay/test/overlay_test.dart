import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_overlay/grant_overlay.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.overlay', () {
    expect(grant.overlay.name, 'overlay');
    expect(grant.overlay, same(grant.overlay));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.overlay, PermissionStatus.denied);
    expect(await grant.overlay.status(), PermissionStatus.denied);
    fake.onOpenSettings(grant.overlay, PermissionStatus.granted);
    expect(await grant.overlay.openSettings(), PermissionStatus.granted);
    expect(await grant.overlay.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.overlay.status(), PermissionStatus.unsupported);
  });
}
