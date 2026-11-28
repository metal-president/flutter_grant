import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_phone/grant_phone.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.phone', () {
    expect(grant.phone.name, 'phone');
    expect(grant.phone, same(grant.phone));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.phone, PermissionStatus.denied);
    expect(await grant.phone.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.phone,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.phone.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.phone.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.phone.status(), PermissionStatus.unsupported);
  });
}
