import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_sms/grant_sms.dart';
import 'package:grant_sms/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 36 (target 36) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 36, targetSdk: 36),
            declared: {
              'android.permission.SEND_SMS',
              'android.permission.RECEIVE_SMS',
              'android.permission.READ_SMS',
              'android.permission.RECEIVE_WAP_PUSH',
              'android.permission.RECEIVE_MMS',
            },
          )
          ..grantOnRequest = {
            'android.permission.SEND_SMS',
            'android.permission.RECEIVE_SMS',
            'android.permission.READ_SMS',
            'android.permission.RECEIVE_WAP_PUSH',
            'android.permission.RECEIVE_MMS',
          };
    AndroidPermissions.platform = android;
    final backend = androidSmsPermissionBackend();
    expect(await backend.status(grant.sms), PermissionStatus.notDetermined);
    expect(
      await backend.request(grant.sms, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.SEND_SMS',
      'android.permission.RECEIVE_SMS',
      'android.permission.READ_SMS',
      'android.permission.RECEIVE_WAP_PUSH',
      'android.permission.RECEIVE_MMS',
    ]);
    expect(await backend.status(grant.sms), PermissionStatus.granted);
  });

  test('Android 36 (target 36) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 36, targetSdk: 36),
    );
    expect(
      () => androidSmsPermissionBackend().status(grant.sms),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
