import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_photos/grant_photos.dart';
import 'package:grant_photos/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 32 (target 32) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 32, targetSdk: 32),
      declared: {'android.permission.READ_EXTERNAL_STORAGE'},
    )..grantOnRequest = {'android.permission.READ_EXTERNAL_STORAGE'};
    AndroidPermissions.platform = android;
    final backend = androidPhotosPermissionBackend();
    expect(await backend.status(grant.photos), PermissionStatus.notDetermined);
    expect(
      await backend.request(grant.photos, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.READ_EXTERNAL_STORAGE',
    ]);
    expect(await backend.status(grant.photos), PermissionStatus.granted);
  });

  test('Android 32 (target 32) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 32, targetSdk: 32),
    );
    expect(
      () => androidPhotosPermissionBackend().status(grant.photos),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('Android 33 (target 33) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 33, targetSdk: 33),
            declared: {
              'android.permission.READ_MEDIA_IMAGES',
              'android.permission.READ_MEDIA_VIDEO',
            },
          )
          ..grantOnRequest = {
            'android.permission.READ_MEDIA_IMAGES',
            'android.permission.READ_MEDIA_VIDEO',
          };
    AndroidPermissions.platform = android;
    final backend = androidPhotosPermissionBackend();
    expect(await backend.status(grant.photos), PermissionStatus.notDetermined);
    expect(
      await backend.request(grant.photos, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.READ_MEDIA_IMAGES',
      'android.permission.READ_MEDIA_VIDEO',
    ]);
    expect(await backend.status(grant.photos), PermissionStatus.granted);
  });

  test('Android 33 (target 33) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 33),
    );
    expect(
      () => androidPhotosPermissionBackend().status(grant.photos),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('Android 34 (target 34) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 34, targetSdk: 34),
            declared: {
              'android.permission.READ_MEDIA_IMAGES',
              'android.permission.READ_MEDIA_VIDEO',
              'android.permission.READ_MEDIA_VISUAL_USER_SELECTED',
            },
          )
          ..grantOnRequest = {
            'android.permission.READ_MEDIA_IMAGES',
            'android.permission.READ_MEDIA_VIDEO',
            'android.permission.READ_MEDIA_VISUAL_USER_SELECTED',
          };
    AndroidPermissions.platform = android;
    final backend = androidPhotosPermissionBackend();
    expect(await backend.status(grant.photos), PermissionStatus.notDetermined);
    expect(
      await backend.request(grant.photos, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.READ_MEDIA_IMAGES',
      'android.permission.READ_MEDIA_VIDEO',
      'android.permission.READ_MEDIA_VISUAL_USER_SELECTED',
    ]);
    expect(await backend.status(grant.photos), PermissionStatus.granted);
  });

  test('Android 34 (target 34) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 34, targetSdk: 34),
    );
    expect(
      () => androidPhotosPermissionBackend().status(grant.photos),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('selected photos only is limited', () async {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 34, targetSdk: 34),
      declared: {
        'android.permission.READ_MEDIA_IMAGES',
        'android.permission.READ_MEDIA_VISUAL_USER_SELECTED',
      },
    )..grantOnRequest = {'android.permission.READ_MEDIA_VISUAL_USER_SELECTED'};
    final backend = androidPhotosPermissionBackend();
    expect(
      (await backend.request(grant.photos, null)).status,
      PermissionStatus.limited,
    );
    expect(await backend.status(grant.photos), PermissionStatus.limited);
  });

  test('a request while limited shows nothing, as on iOS', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 34, targetSdk: 34),
      declared: {
        'android.permission.READ_MEDIA_IMAGES',
        'android.permission.READ_MEDIA_VISUAL_USER_SELECTED',
      },
    )..grantOnRequest = {'android.permission.READ_MEDIA_VISUAL_USER_SELECTED'};
    AndroidPermissions.platform = android;
    final backend = androidPhotosPermissionBackend();
    await backend.request(grant.photos, null);
    expect(
      await backend.request(grant.photos, null),
      const RequestResult(
        PermissionStatus.limited,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(android.requests, hasLength(1));
  });
}
