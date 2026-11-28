import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_microphone/grant_microphone.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.microphone', () {
    expect(grant.microphone.name, 'microphone');
    expect(grant.microphone, same(grant.microphone));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.microphone, PermissionStatus.denied);
    expect(await grant.microphone.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.microphone,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.microphone.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.microphone.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.microphone.status(), PermissionStatus.unsupported);
  });
}
