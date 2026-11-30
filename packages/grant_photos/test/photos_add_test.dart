import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/testing.dart';
import 'package:grant_photos/grant_photos.dart';
import 'package:grant_photos/src/backend_native.dart';

const _write = 'android.permission.WRITE_EXTERNAL_STORAGE';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('is grant.photosAdd, apart from grant.photos', () {
    expect(grant.photosAdd.name, 'photosAdd');
    expect(grant.photosAdd.name, isNot(grant.photos.name));
  });

  test('Android 10 and later need no permission', () async {
    final android = FakeAndroidPlatform(version: (sdk: 29, targetSdk: 29));
    AndroidPermissions.platform = android;
    expect(
      await androidPhotosAddPermissionBackend().status(grant.photosAdd),
      PermissionStatus.granted,
    );
    expect(android.requests, isEmpty);
  });

  test('Android 9 asks for storage', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 28, targetSdk: 28),
      declared: {_write},
    )..grantOnRequest = {_write};
    AndroidPermissions.platform = android;
    final result = await androidPhotosAddPermissionBackend().request(
      grant.photosAdd,
      null,
    );
    expect(result.status, PermissionStatus.granted);
    expect(android.requests.single, [_write]);
  });

  test('goes through the fake on its own', () async {
    final fake = FakeGrant()
      ..setStatus(grant.photosAdd, PermissionStatus.granted)
      ..setStatus(grant.photos, PermissionStatus.denied);
    GrantTesting.install(fake);
    addTearDown(GrantTesting.reset);
    expect(await grant.photosAdd.status(), PermissionStatus.granted);
    expect(await grant.photos.status(), PermissionStatus.denied);
  });

  test('is unsupported off iOS and Android', () async {
    expect(await grant.photosAdd.status(), PermissionStatus.unsupported);
  });
}
