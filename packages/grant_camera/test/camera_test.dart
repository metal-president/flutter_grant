import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_camera/grant_camera.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.camera', () {
    expect(grant.camera.name, 'camera');
    expect(grant.camera, same(grant.camera));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.camera, PermissionStatus.denied);
    expect(await grant.camera.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.camera,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.camera.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.camera.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.camera.status(), PermissionStatus.unsupported);
  });
}
