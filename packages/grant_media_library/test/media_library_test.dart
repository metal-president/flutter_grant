import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_media_library/grant_media_library.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.mediaLibrary', () {
    expect(grant.mediaLibrary.name, 'mediaLibrary');
    expect(grant.mediaLibrary, same(grant.mediaLibrary));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.mediaLibrary, PermissionStatus.denied);
    expect(await grant.mediaLibrary.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.mediaLibrary,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.mediaLibrary.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.mediaLibrary.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.mediaLibrary.status(), PermissionStatus.unsupported);
  });
}
