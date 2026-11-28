import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_speech/grant_speech.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.speech', () {
    expect(grant.speech.name, 'speech');
    expect(grant.speech, same(grant.speech));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.speech, PermissionStatus.denied);
    expect(await grant.speech.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.speech,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.speech.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.speech.status(), PermissionStatus.granted);
  });

  test('service status goes through the installed backend', () async {
    fake.setServiceStatus(grant.speech, ServiceStatus.disabled);
    expect(await grant.speech.serviceStatus(), ServiceStatus.disabled);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.speech.status(), PermissionStatus.unsupported);
  });
}
