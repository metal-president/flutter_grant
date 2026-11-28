import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_local_network/grant_local_network.dart';
import 'package:grant_local_network/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 36 (target 36) needs no permission', () async {
    final android = FakeAndroidPlatform(version: (sdk: 36, targetSdk: 36));
    AndroidPermissions.platform = android;
    expect(
      await androidLocalNetworkPermissionBackend().status(grant.localNetwork),
      PermissionStatus.granted,
    );
    expect(android.requests, isEmpty);
  });

  test('Android 37 (target 36) needs no permission', () async {
    final android = FakeAndroidPlatform(version: (sdk: 37, targetSdk: 36));
    AndroidPermissions.platform = android;
    expect(
      await androidLocalNetworkPermissionBackend().status(grant.localNetwork),
      PermissionStatus.granted,
    );
    expect(android.requests, isEmpty);
  });

  test('Android 37 (target 37) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 37, targetSdk: 37),
      declared: {'android.permission.ACCESS_LOCAL_NETWORK'},
    )..grantOnRequest = {'android.permission.ACCESS_LOCAL_NETWORK'};
    AndroidPermissions.platform = android;
    final backend = androidLocalNetworkPermissionBackend();
    expect(
      await backend.status(grant.localNetwork),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.localNetwork, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.ACCESS_LOCAL_NETWORK',
    ]);
    expect(await backend.status(grant.localNetwork), PermissionStatus.granted);
  });

  test('Android 37 (target 37) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 37, targetSdk: 37),
    );
    expect(
      () => androidLocalNetworkPermissionBackend().status(grant.localNetwork),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
