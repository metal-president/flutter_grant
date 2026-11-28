import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_contacts/grant_contacts.dart';
import 'package:grant_contacts/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 36 (target 36) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 36, targetSdk: 36),
            declared: {
              'android.permission.READ_CONTACTS',
              'android.permission.WRITE_CONTACTS',
            },
          )
          ..grantOnRequest = {
            'android.permission.READ_CONTACTS',
            'android.permission.WRITE_CONTACTS',
          };
    AndroidPermissions.platform = android;
    final backend = androidContactsPermissionBackend();
    expect(
      await backend.status(grant.contacts),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.contacts, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.READ_CONTACTS',
      'android.permission.WRITE_CONTACTS',
    ]);
    expect(await backend.status(grant.contacts), PermissionStatus.granted);
  });

  test('Android 36 (target 36) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 36, targetSdk: 36),
    );
    expect(
      () => androidContactsPermissionBackend().status(grant.contacts),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
