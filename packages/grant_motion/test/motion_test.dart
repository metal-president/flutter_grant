import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_motion/grant_motion.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.motion', () {
    expect(grant.motion.name, 'motion');
    expect(grant.motion, same(grant.motion));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.motion, PermissionStatus.denied);
    expect(await grant.motion.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.motion,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.motion.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.motion.status(), PermissionStatus.granted);
  });

  test('service status goes through the installed backend', () async {
    fake.setServiceStatus(grant.motion, ServiceStatus.disabled);
    expect(await grant.motion.serviceStatus(), ServiceStatus.disabled);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.motion.status(), PermissionStatus.unsupported);
  });
}
