import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_contacts/grant_contacts.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.contacts', () {
    expect(grant.contacts.name, 'contacts');
    expect(grant.contacts, same(grant.contacts));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.contacts, PermissionStatus.denied);
    expect(await grant.contacts.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.contacts,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.contacts.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.contacts.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.contacts.status(), PermissionStatus.unsupported);
  });
}
