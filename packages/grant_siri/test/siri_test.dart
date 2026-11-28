import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_siri/grant_siri.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.siri', () {
    expect(grant.siri.name, 'siri');
    expect(grant.siri, same(grant.siri));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.siri, PermissionStatus.denied);
    expect(await grant.siri.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.siri,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.siri.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.siri.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.siri.status(), PermissionStatus.unsupported);
  });
}
