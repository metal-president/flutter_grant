import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_all_files/grant_all_files.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.allFiles', () {
    expect(grant.allFiles.name, 'allFiles');
    expect(grant.allFiles, same(grant.allFiles));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.allFiles, PermissionStatus.denied);
    expect(await grant.allFiles.status(), PermissionStatus.denied);
    fake.onOpenSettings(grant.allFiles, PermissionStatus.granted);
    expect(await grant.allFiles.openSettings(), PermissionStatus.granted);
    expect(await grant.allFiles.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.allFiles.status(), PermissionStatus.unsupported);
  });
}
