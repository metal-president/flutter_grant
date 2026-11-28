import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_microphone/grant_microphone.dart';
import 'package:grant_microphone/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 36 (target 36) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 36, targetSdk: 36),
      declared: {'android.permission.RECORD_AUDIO'},
    )..grantOnRequest = {'android.permission.RECORD_AUDIO'};
    AndroidPermissions.platform = android;
    final backend = androidMicrophonePermissionBackend();
    expect(
      await backend.status(grant.microphone),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.microphone, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, ['android.permission.RECORD_AUDIO']);
    expect(await backend.status(grant.microphone), PermissionStatus.granted);
  });

  test('Android 36 (target 36) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 36, targetSdk: 36),
    );
    expect(
      () => androidMicrophonePermissionBackend().status(grant.microphone),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
