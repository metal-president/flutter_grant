import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_location/grant_location.dart';
import 'package:grant_location/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 36 (target 36) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 36, targetSdk: 36),
            declared: {
              'android.permission.ACCESS_FINE_LOCATION',
              'android.permission.ACCESS_COARSE_LOCATION',
            },
          )
          ..grantOnRequest = {
            'android.permission.ACCESS_FINE_LOCATION',
            'android.permission.ACCESS_COARSE_LOCATION',
          };
    AndroidPermissions.platform = android;
    final backend = androidLocationPermissionBackend();
    expect(
      await backend.status(grant.location),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.location, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.ACCESS_FINE_LOCATION',
      'android.permission.ACCESS_COARSE_LOCATION',
    ]);
    expect(await backend.status(grant.location), PermissionStatus.granted);
  });

  test('Android 36 (target 36) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 36, targetSdk: 36),
    );
    expect(
      () => androidLocationPermissionBackend().status(grant.location),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('approximate location only is limited', () async {
    AndroidPermissions.platform = FakeAndroidPlatform(
      declared: {
        'android.permission.ACCESS_FINE_LOCATION',
        'android.permission.ACCESS_COARSE_LOCATION',
      },
    )..grantOnRequest = {'android.permission.ACCESS_COARSE_LOCATION'};
    final backend = androidLocationPermissionBackend();
    expect(
      (await backend.request(grant.location, null)).status,
      PermissionStatus.limited,
    );
  });

  test('a request while limited shows nothing, as on iOS', () async {
    final android = FakeAndroidPlatform(
      declared: {
        'android.permission.ACCESS_FINE_LOCATION',
        'android.permission.ACCESS_COARSE_LOCATION',
      },
    )..grantOnRequest = {'android.permission.ACCESS_COARSE_LOCATION'};
    AndroidPermissions.platform = android;
    final backend = androidLocationPermissionBackend();
    await backend.request(grant.location, null);
    expect(
      await backend.request(grant.location, null),
      const RequestResult(
        PermissionStatus.limited,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(android.requests, hasLength(1));
  });

  test(
    'approximate location is granted when the app asks for no more',
    () async {
      AndroidPermissions.platform = FakeAndroidPlatform(
        declared: {'android.permission.ACCESS_COARSE_LOCATION'},
      )..grantOnRequest = {'android.permission.ACCESS_COARSE_LOCATION'};
      expect(
        (await androidLocationPermissionBackend().request(
          grant.location,
          null,
        )).status,
        PermissionStatus.granted,
      );
    },
  );

  test('service status', () async {
    final backend = androidLocationPermissionBackend(
      serviceStatusOf: () => ServiceStatus.disabled,
    );
    expect(await backend.serviceStatus(grant.location), ServiceStatus.disabled);
  });
}
