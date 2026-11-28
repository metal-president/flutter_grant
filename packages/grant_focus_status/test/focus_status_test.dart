import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_focus_status/grant_focus_status.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.focusStatus', () {
    expect(grant.focusStatus.name, 'focusStatus');
    expect(grant.focusStatus, same(grant.focusStatus));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.focusStatus, PermissionStatus.denied);
    expect(await grant.focusStatus.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.focusStatus,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.focusStatus.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.focusStatus.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.focusStatus.status(), PermissionStatus.unsupported);
  });
}
