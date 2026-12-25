import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_photos/grant_photos.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.photos', () {
    expect(grant.photos.name, 'photos');
    expect(grant.photos, same(grant.photos));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.photos, PermissionStatus.denied);
    expect(await grant.photos.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.photos,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.photos.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.photos.status(), PermissionStatus.granted);
  });

  test('presentLimitedPicker at the same time asks once', () async {
    const result = RequestResult(
      PermissionStatus.limited,
      dialog: PromptDialog.shown,
    );
    fake.onRequestMore(grant.photos, result);
    expect(
      await Future.wait([
        grant.photos.presentLimitedPicker(),
        grant.photos.presentLimitedPicker(),
      ]),
      [result, result],
    );
    expect(fake.callCount('requestMore', grant.photos), 1);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.photos.status(), PermissionStatus.unsupported);
  });
}
