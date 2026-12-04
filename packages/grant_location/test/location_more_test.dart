import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/testing.dart';
import 'package:grant_location/grant_location.dart';
import 'package:grant_location/src/backend_native.dart';

const _fine = 'android.permission.ACCESS_FINE_LOCATION';
const _coarse = 'android.permission.ACCESS_COARSE_LOCATION';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  group('Android requestPrecise', () {
    test('from approximate location asks for precise location', () async {
      final android = FakeAndroidPlatform(declared: {_fine, _coarse})
        ..state[_coarse] = AndroidPermissionState.granted
        ..state[_fine] = AndroidPermissionState.denied
        ..grantOnRequest = {_fine, _coarse};
      AndroidPermissions.platform = android;
      final result = await androidLocationPermissionBackend().requestMore(
        grant.location,
        null,
      );
      expect(
        result,
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      expect(android.requests.single, [_fine, _coarse]);
    });

    test(
      'a declined upgrade without a sign of the dialog is unknown',
      () async {
        final android = FakeAndroidPlatform(declared: {_fine, _coarse})
          ..state[_coarse] = AndroidPermissionState.granted
          ..state[_fine] = AndroidPermissionState.denied
          ..grantOnRequest = {_coarse}
          ..dialog = PromptDialog.notShown;
        AndroidPermissions.platform = android;
        final result = await androidLocationPermissionBackend().requestMore(
          grant.location,
          null,
        );
        expect(
          result,
          const RequestResult(
            PermissionStatus.limited,
            dialog: PromptDialog.unknown,
          ),
        );
      },
    );

    test('a declined upgrade that showed the dialog says so', () async {
      final android = FakeAndroidPlatform(declared: {_fine, _coarse})
        ..state[_coarse] = AndroidPermissionState.granted
        ..state[_fine] = AndroidPermissionState.denied
        ..grantOnRequest = {_coarse};
      AndroidPermissions.platform = android;
      final result = await androidLocationPermissionBackend().requestMore(
        grant.location,
        null,
      );
      expect(
        result,
        const RequestResult(
          PermissionStatus.limited,
          dialog: PromptDialog.shown,
        ),
      );
    });

    test('other states are returned without asking', () async {
      final android = FakeAndroidPlatform(declared: {_fine, _coarse});
      AndroidPermissions.platform = android;
      final result = await androidLocationPermissionBackend().requestMore(
        grant.location,
        null,
      );
      expect(result.status, PermissionStatus.notDetermined);
      expect(result.dialog, PromptDialog.notShown);
      expect(android.requests, isEmpty);
    });

    test('service changes follow the providers broadcast', () async {
      var on = true;
      final android = FakeAndroidPlatform();
      AndroidPermissions.platform = android;
      final backend = androidLocationPermissionBackend(
        serviceStatusOf: () =>
            on ? ServiceStatus.enabled : ServiceStatus.disabled,
      );
      final seen = <ServiceStatus>[];
      final sub = backend.serviceStatusChanges(grant.location).listen(seen.add);
      await Future<void>.delayed(Duration.zero);
      on = false;
      android.broadcast('android.location.PROVIDERS_CHANGED');
      await Future<void>.delayed(Duration.zero);
      expect(seen, [ServiceStatus.enabled, ServiceStatus.disabled]);
      await sub.cancel();
      expect(await backend.openServiceSettings(grant.location), isTrue);
      expect(android.opened, ['android.settings.LOCATION_SOURCE_SETTINGS']);
    });
  });

  group('API', () {
    late FakeGrant fake;
    setUp(() => GrantTesting.install(fake = FakeGrant()));
    tearDown(GrantTesting.reset);

    test('requestPrecise passes the purpose key', () async {
      fake.onRequestMore(
        grant.location,
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      await grant.location.requestPrecise(purposeKey: 'Navigation');
      expect(
        fake.calls.last.options,
        const PreciseLocationOptions(purposeKey: 'Navigation'),
      );
      expect(
        const PreciseLocationOptions().toString(),
        contains('purposeKey: null'),
      );
    });

    test('service status changes and settings', () async {
      fake
        ..setServiceStatus(grant.location, ServiceStatus.enabled)
        ..onOpenServiceSettings(grant.location, true);
      expect(
        await grant.location.serviceStatusChanges.first,
        ServiceStatus.enabled,
      );
      expect(await grant.location.openServiceSettings(), isTrue);
    });
  });
}
