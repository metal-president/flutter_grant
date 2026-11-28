import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_sms/grant_sms.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.sms', () {
    expect(grant.sms.name, 'sms');
    expect(grant.sms, same(grant.sms));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.sms, PermissionStatus.denied);
    expect(await grant.sms.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.sms,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.sms.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.sms.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.sms.status(), PermissionStatus.unsupported);
  });
}
