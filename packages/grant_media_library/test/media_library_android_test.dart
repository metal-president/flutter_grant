import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_media_library/grant_media_library.dart';
import 'package:grant_media_library/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 32 (target 32) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 32, targetSdk: 32),
      declared: {'android.permission.READ_EXTERNAL_STORAGE'},
    )..grantOnRequest = {'android.permission.READ_EXTERNAL_STORAGE'};
    AndroidPermissions.platform = android;
    final backend = androidMediaLibraryPermissionBackend();
    expect(
      await backend.status(grant.mediaLibrary),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.mediaLibrary, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.READ_EXTERNAL_STORAGE',
    ]);
    expect(await backend.status(grant.mediaLibrary), PermissionStatus.granted);
  });

  test('Android 32 (target 32) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 32, targetSdk: 32),
    );
    expect(
      () => androidMediaLibraryPermissionBackend().status(grant.mediaLibrary),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('Android 33 (target 33) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 33),
      declared: {'android.permission.READ_MEDIA_AUDIO'},
    )..grantOnRequest = {'android.permission.READ_MEDIA_AUDIO'};
    AndroidPermissions.platform = android;
    final backend = androidMediaLibraryPermissionBackend();
    expect(
      await backend.status(grant.mediaLibrary),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.mediaLibrary, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, ['android.permission.READ_MEDIA_AUDIO']);
    expect(await backend.status(grant.mediaLibrary), PermissionStatus.granted);
  });

  test('Android 33 (target 33) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 33),
    );
    expect(
      () => androidMediaLibraryPermissionBackend().status(grant.mediaLibrary),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
