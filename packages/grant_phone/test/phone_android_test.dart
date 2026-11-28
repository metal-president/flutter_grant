import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_phone/grant_phone.dart';
import 'package:grant_phone/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 25 (target 25) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 25, targetSdk: 25),
            declared: {
              'android.permission.READ_PHONE_STATE',
              'android.permission.CALL_PHONE',
              'android.permission.READ_CALL_LOG',
              'android.permission.WRITE_CALL_LOG',
              'com.android.voicemail.permission.ADD_VOICEMAIL',
              'android.permission.USE_SIP',
            },
          )
          ..grantOnRequest = {
            'android.permission.READ_PHONE_STATE',
            'android.permission.CALL_PHONE',
            'android.permission.READ_CALL_LOG',
            'android.permission.WRITE_CALL_LOG',
            'com.android.voicemail.permission.ADD_VOICEMAIL',
            'android.permission.USE_SIP',
          };
    AndroidPermissions.platform = android;
    final backend = androidPhonePermissionBackend();
    expect(await backend.status(grant.phone), PermissionStatus.notDetermined);
    expect(
      await backend.request(grant.phone, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.READ_PHONE_STATE',
      'android.permission.CALL_PHONE',
      'android.permission.READ_CALL_LOG',
      'android.permission.WRITE_CALL_LOG',
      'com.android.voicemail.permission.ADD_VOICEMAIL',
      'android.permission.USE_SIP',
    ]);
    expect(await backend.status(grant.phone), PermissionStatus.granted);
  });

  test('Android 25 (target 25) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 25, targetSdk: 25),
    );
    expect(
      () => androidPhonePermissionBackend().status(grant.phone),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('Android 26 (target 26) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 26, targetSdk: 26),
            declared: {
              'android.permission.READ_PHONE_STATE',
              'android.permission.CALL_PHONE',
              'android.permission.READ_PHONE_NUMBERS',
              'android.permission.ANSWER_PHONE_CALLS',
              'android.permission.READ_CALL_LOG',
              'android.permission.WRITE_CALL_LOG',
              'com.android.voicemail.permission.ADD_VOICEMAIL',
              'android.permission.USE_SIP',
            },
          )
          ..grantOnRequest = {
            'android.permission.READ_PHONE_STATE',
            'android.permission.CALL_PHONE',
            'android.permission.READ_PHONE_NUMBERS',
            'android.permission.ANSWER_PHONE_CALLS',
            'android.permission.READ_CALL_LOG',
            'android.permission.WRITE_CALL_LOG',
            'com.android.voicemail.permission.ADD_VOICEMAIL',
            'android.permission.USE_SIP',
          };
    AndroidPermissions.platform = android;
    final backend = androidPhonePermissionBackend();
    expect(await backend.status(grant.phone), PermissionStatus.notDetermined);
    expect(
      await backend.request(grant.phone, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.READ_PHONE_STATE',
      'android.permission.CALL_PHONE',
      'android.permission.READ_PHONE_NUMBERS',
      'android.permission.ANSWER_PHONE_CALLS',
      'android.permission.READ_CALL_LOG',
      'android.permission.WRITE_CALL_LOG',
      'com.android.voicemail.permission.ADD_VOICEMAIL',
      'android.permission.USE_SIP',
    ]);
    expect(await backend.status(grant.phone), PermissionStatus.granted);
  });

  test('Android 26 (target 26) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 26, targetSdk: 26),
    );
    expect(
      () => androidPhonePermissionBackend().status(grant.phone),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
