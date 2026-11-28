import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/testing.dart';
import 'package:grant_location_always/grant_location_always.dart';
import 'package:grant_location_always/src/backend_native.dart';

const _background = 'android.permission.ACCESS_BACKGROUND_LOCATION';
const _fine = 'android.permission.ACCESS_FINE_LOCATION';
const _coarse = 'android.permission.ACCESS_COARSE_LOCATION';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeGrant fake;

  // grant.location goes to the fake; the backend under test is called
  // directly.
  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(() {
    GrantTesting.reset();
    AndroidPermissions.platform = const JniAndroidPlatform();
  });

  test('asks for location while in use first, then background', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 30, targetSdk: 30),
      declared: {_background},
    )..grantOnRequest = {_background};
    AndroidPermissions.platform = android;
    fake
      ..setStatus(grant.location, PermissionStatus.notDetermined)
      ..onRequest(
        grant.location,
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
    final result = await androidLocationAlwaysPermissionBackend().request(
      grant.locationAlways,
      null,
    );
    expect(
      result,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(fake.requestCount(grant.location), 1);
    expect(android.requests.single, [_background]);
  });

  test('stops when location while in use is declined', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 30, targetSdk: 30),
      declared: {_background},
    );
    AndroidPermissions.platform = android;
    fake
      ..setStatus(grant.location, PermissionStatus.notDetermined)
      ..onRequest(
        grant.location,
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.shown,
        ),
      );
    final result = await androidLocationAlwaysPermissionBackend().request(
      grant.locationAlways,
      null,
    );
    expect(result.status, PermissionStatus.notDetermined);
    expect(result.dialog, PromptDialog.shown);
    expect(android.requests, isEmpty);
  });

  test('skips the first step when location is already allowed', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 30, targetSdk: 30),
      declared: {_background},
    )..dialog = PromptDialog.notShown;
    AndroidPermissions.platform = android;
    fake.setStatus(grant.location, PermissionStatus.limited);
    final result = await androidLocationAlwaysPermissionBackend().request(
      grant.locationAlways,
      null,
    );
    expect(
      result,
      const RequestResult(
        PermissionStatus.denied,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(fake.requestCount(grant.location), 0);
  });

  test('before Android 10 it is location itself', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 28, targetSdk: 28),
      declared: {_fine, _coarse},
    )..grantOnRequest = {_fine, _coarse};
    AndroidPermissions.platform = android;
    final result = await androidLocationAlwaysPermissionBackend().request(
      grant.locationAlways,
      null,
    );
    expect(result.status, PermissionStatus.granted);
    expect(android.requests.single, [_fine, _coarse]);
  });

  test('service status is that of location', () async {
    AndroidPermissions.platform = FakeAndroidPlatform();
    fake.setServiceStatus(grant.location, ServiceStatus.disabled);
    expect(
      await androidLocationAlwaysPermissionBackend().serviceStatus(
        grant.locationAlways,
      ),
      ServiceStatus.disabled,
    );
  });
}
