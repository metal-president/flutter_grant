import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_install_packages/grant_install_packages.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.installPackages', () {
    expect(grant.installPackages.name, 'installPackages');
    expect(grant.installPackages, same(grant.installPackages));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.installPackages, PermissionStatus.denied);
    expect(await grant.installPackages.status(), PermissionStatus.denied);
    fake.onOpenSettings(grant.installPackages, PermissionStatus.granted);
    expect(
      await grant.installPackages.openSettings(),
      PermissionStatus.granted,
    );
    expect(await grant.installPackages.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.installPackages.status(), PermissionStatus.unsupported);
  });
}
