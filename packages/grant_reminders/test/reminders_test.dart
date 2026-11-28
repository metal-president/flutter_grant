import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_reminders/grant_reminders.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.reminders', () {
    expect(grant.reminders.name, 'reminders');
    expect(grant.reminders, same(grant.reminders));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.reminders, PermissionStatus.denied);
    expect(await grant.reminders.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.reminders,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.reminders.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.reminders.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.reminders.status(), PermissionStatus.unsupported);
  });
}
