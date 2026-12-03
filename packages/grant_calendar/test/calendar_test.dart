import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_calendar/grant_calendar.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.calendar', () {
    expect(grant.calendar.name, 'calendar');
    expect(grant.calendar, same(grant.calendar));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.calendar, PermissionStatus.denied);
    expect(await grant.calendar.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.calendar,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.calendar.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.calendar.status(), PermissionStatus.granted);
  });

  test('ensure() asks to raise write-only access to full access', () async {
    fake
      ..setStatus(grant.calendar, PermissionStatus.limited)
      ..onRequest(
        grant.calendar,
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
    expect(await grant.calendar.ensure(), PermissionStatus.granted);
    expect(fake.requestCount(grant.calendar), 1);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.calendar.status(), PermissionStatus.unsupported);
  });
}
