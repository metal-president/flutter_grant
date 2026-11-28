import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_camera/grant_camera.dart';
import 'package:grant_camera/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 36 (target 36) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 36, targetSdk: 36),
      declared: {'android.permission.CAMERA'},
    )..grantOnRequest = {'android.permission.CAMERA'};
    AndroidPermissions.platform = android;
    final backend = androidCameraPermissionBackend();
    expect(await backend.status(grant.camera), PermissionStatus.notDetermined);
    expect(
      await backend.request(grant.camera, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, ['android.permission.CAMERA']);
    expect(await backend.status(grant.camera), PermissionStatus.granted);
  });

  test('Android 36 (target 36) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 36, targetSdk: 36),
    );
    expect(
      () => androidCameraPermissionBackend().status(grant.camera),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
