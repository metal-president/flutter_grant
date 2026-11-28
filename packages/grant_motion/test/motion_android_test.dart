import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_motion/grant_motion.dart';
import 'package:grant_motion/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 28 (target 28) needs no permission', () async {
    final android = FakeAndroidPlatform(version: (sdk: 28, targetSdk: 28));
    AndroidPermissions.platform = android;
    expect(
      await androidMotionPermissionBackend().status(grant.motion),
      PermissionStatus.granted,
    );
    expect(android.requests, isEmpty);
  });

  test('Android 29 (target 29) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 29, targetSdk: 29),
      declared: {'android.permission.ACTIVITY_RECOGNITION'},
    )..grantOnRequest = {'android.permission.ACTIVITY_RECOGNITION'};
    AndroidPermissions.platform = android;
    final backend = androidMotionPermissionBackend();
    expect(await backend.status(grant.motion), PermissionStatus.notDetermined);
    expect(
      await backend.request(grant.motion, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.ACTIVITY_RECOGNITION',
    ]);
    expect(await backend.status(grant.motion), PermissionStatus.granted);
  });

  test('Android 29 (target 29) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 29, targetSdk: 29),
    );
    expect(
      () => androidMotionPermissionBackend().status(grant.motion),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
