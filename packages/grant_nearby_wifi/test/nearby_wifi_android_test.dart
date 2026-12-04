import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';
import 'package:grant_nearby_wifi/src/backend_native.dart';

const _fine = 'android.permission.ACCESS_FINE_LOCATION';
const _coarse = 'android.permission.ACCESS_COARSE_LOCATION';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test(
    'Android 32 (target 32) asks for precise and approximate location',
    () async {
      // Android adds approximate location to apps that declare precise
      // location.
      final android = FakeAndroidPlatform(
        version: (sdk: 32, targetSdk: 32),
        declared: {_fine, _coarse},
      )..grantOnRequest = {_fine, _coarse};
      AndroidPermissions.platform = android;
      final backend = androidNearbyWifiPermissionBackend();
      expect(
        await backend.status(grant.nearbyWifi),
        PermissionStatus.notDetermined,
      );
      expect(
        await backend.request(grant.nearbyWifi, null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      // Android 12 and 12L ignore a request for precise location alone.
      expect(android.requests.single, [_fine, _coarse]);
      expect(await backend.status(grant.nearbyWifi), PermissionStatus.granted);
    },
  );

  test(
    'Android 31 (target 31) is denied with approximate location only',
    () async {
      final android = FakeAndroidPlatform(
        version: (sdk: 31, targetSdk: 31),
        declared: {_fine, _coarse},
      )..grantOnRequest = {_coarse};
      AndroidPermissions.platform = android;
      final backend = androidNearbyWifiPermissionBackend();
      expect(
        (await backend.request(grant.nearbyWifi, null)).status,
        PermissionStatus.denied,
      );
      expect(android.requests.single, [_fine, _coarse]);
    },
  );

  test('Android 30 (target 30) asks for precise location alone', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 30, targetSdk: 30),
      declared: {_fine},
    )..grantOnRequest = {_fine};
    AndroidPermissions.platform = android;
    final backend = androidNearbyWifiPermissionBackend();
    expect(
      await backend.request(grant.nearbyWifi, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [_fine]);
  });

  test('Android 31 (target 31) from approximate location needs the settings '
      'once Android stops asking', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 31, targetSdk: 31),
            declared: {_fine, _coarse},
          )
          ..state[_coarse] = AndroidPermissionState.granted
          ..state[_fine] = AndroidPermissionState.denied
          ..grantOnRequest = {_coarse}
          ..dialog = PromptDialog.notShown;
    AndroidPermissions.platform = android;
    final result = await androidNearbyWifiPermissionBackend().request(
      grant.nearbyWifi,
      null,
    );
    expect(
      result,
      const RequestResult(
        PermissionStatus.denied,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(result.needsSettings, isTrue);
    expect(android.requests.single, [_fine, _coarse]);
  });

  test('Android 32 (target 32) with $_coarse alone fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 32, targetSdk: 32),
      declared: {_coarse},
    );
    expect(
      () => androidNearbyWifiPermissionBackend().status(grant.nearbyWifi),
      throwsA(
        isA<GrantConfigurationException>().having(
          (e) => e.message,
          'message',
          contains('$_fine" android:maxSdkVersion="32"'),
        ),
      ),
    );
  });

  test('Android 32 (target 32) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 32, targetSdk: 32),
    );
    expect(
      () => androidNearbyWifiPermissionBackend().status(grant.nearbyWifi),
      throwsA(
        isA<GrantConfigurationException>().having(
          (e) => e.message,
          'message',
          allOf(contains(_fine), isNot(contains(_coarse))),
        ),
      ),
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
