import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_bluetooth/grant_bluetooth.dart';
import 'package:grant_bluetooth/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 30 (target 30) needs no permission', () async {
    final android = FakeAndroidPlatform(version: (sdk: 30, targetSdk: 30));
    AndroidPermissions.platform = android;
    expect(
      await androidBluetoothPermissionBackend().status(grant.bluetooth),
      PermissionStatus.granted,
    );
    expect(android.requests, isEmpty);
  });

  test('Android 31 (target 31) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 31, targetSdk: 31),
            declared: {
              'android.permission.BLUETOOTH_SCAN',
              'android.permission.BLUETOOTH_CONNECT',
              'android.permission.BLUETOOTH_ADVERTISE',
            },
          )
          ..grantOnRequest = {
            'android.permission.BLUETOOTH_SCAN',
            'android.permission.BLUETOOTH_CONNECT',
            'android.permission.BLUETOOTH_ADVERTISE',
          };
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend();
    expect(
      await backend.status(grant.bluetooth),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.bluetooth, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.BLUETOOTH_SCAN',
      'android.permission.BLUETOOTH_CONNECT',
      'android.permission.BLUETOOTH_ADVERTISE',
    ]);
    expect(await backend.status(grant.bluetooth), PermissionStatus.granted);
  });

  test('Android 31 (target 31) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 31, targetSdk: 31),
    );
    expect(
      () => androidBluetoothPermissionBackend().status(grant.bluetooth),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('service codes', () async {
    for (final (code, status) in [
      (0, ServiceStatus.enabled),
      (1, ServiceStatus.disabled),
      (2, ServiceStatus.notAvailable),
      (3, ServiceStatus.unknown),
    ]) {
      final backend = androidBluetoothPermissionBackend(
        serviceCode: () => code,
      );
      expect(await backend.serviceStatus(grant.bluetooth), status);
    }
  });
}
