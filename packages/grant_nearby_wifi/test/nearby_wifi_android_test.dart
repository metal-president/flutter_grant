import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';
import 'package:grant_nearby_wifi/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 32 (target 32) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 32, targetSdk: 32),
      declared: {'android.permission.ACCESS_FINE_LOCATION'},
    )..grantOnRequest = {'android.permission.ACCESS_FINE_LOCATION'};
    AndroidPermissions.platform = android;
    final backend = androidNearbyWifiPermissionBackend();
    expect(
      await backend.status(grant.nearbyWifi),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.nearbyWifi, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.ACCESS_FINE_LOCATION',
    ]);
    expect(await backend.status(grant.nearbyWifi), PermissionStatus.granted);
  });

  test('Android 32 (target 32) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 32, targetSdk: 32),
    );
    expect(
      () => androidNearbyWifiPermissionBackend().status(grant.nearbyWifi),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('Android 33 (target 33) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 33),
      declared: {'android.permission.NEARBY_WIFI_DEVICES'},
    )..grantOnRequest = {'android.permission.NEARBY_WIFI_DEVICES'};
    AndroidPermissions.platform = android;
    final backend = androidNearbyWifiPermissionBackend();
    expect(
      await backend.status(grant.nearbyWifi),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.nearbyWifi, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, ['android.permission.NEARBY_WIFI_DEVICES']);
    expect(await backend.status(grant.nearbyWifi), PermissionStatus.granted);
  });

  test('Android 33 (target 33) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 33),
    );
    expect(
      () => androidNearbyWifiPermissionBackend().status(grant.nearbyWifi),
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
      final backend = androidNearbyWifiPermissionBackend(
        serviceCode: () => code,
      );
      expect(await backend.serviceStatus(grant.nearbyWifi), status);
    }
  });
}
