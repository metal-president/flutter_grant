import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_all_files/grant_all_files.dart';
import 'package:grant_all_files/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('opens its settings screen and reads the state on return', () async {
    var allowed = false;
    final android = FakeAndroidPlatform(
      declared: {'android.permission.MANAGE_EXTERNAL_STORAGE'},
    )..onOpen = (_) => allowed = true;
    AndroidPermissions.platform = android;
    final backend = androidAllFilesPermissionBackend(granted: () => allowed);
    expect(await backend.status(grant.allFiles), PermissionStatus.denied);
    expect(
      await backend.openSettings(grant.allFiles, null),
      PermissionStatus.granted,
    );
    expect(android.opened, [
      'android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION+package',
    ]);
  });

  test('needs the manifest entry', () {
    AndroidPermissions.platform = FakeAndroidPlatform();
    expect(
      () =>
          androidAllFilesPermissionBackend(granted: () => false)
              .status(grant.allFiles),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('before Android 11 it is the storage permission', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 29, targetSdk: 29),
            declared: {
              'android.permission.READ_EXTERNAL_STORAGE',
              'android.permission.WRITE_EXTERNAL_STORAGE',
            },
          )
          ..grantOnRequest = {
            'android.permission.READ_EXTERNAL_STORAGE',
            'android.permission.WRITE_EXTERNAL_STORAGE',
          };
    AndroidPermissions.platform = android;
    final backend = androidAllFilesPermissionBackend();
    expect(
      await backend.status(grant.allFiles),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.openSettings(grant.allFiles, null),
      PermissionStatus.granted,
    );
    expect(android.opened, isEmpty);
  });
}
