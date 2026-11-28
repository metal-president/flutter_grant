import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_homekit/grant_homekit.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.homeKit', () {
    expect(grant.homeKit.name, 'homeKit');
    expect(grant.homeKit, same(grant.homeKit));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.homeKit, PermissionStatus.denied);
    expect(await grant.homeKit.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.homeKit,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.homeKit.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.homeKit.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.homeKit.status(), PermissionStatus.unsupported);
  });
}
