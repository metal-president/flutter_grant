import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';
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
    expect(
      result,
      const RequestResult(PermissionStatus.denied, dialog: PromptDialog.shown),
    );
    expect(android.requests, isEmpty);
  });

  test(
    'offers the settings once Android no longer asks for location',
    () async {
      final android = FakeAndroidPlatform(
        version: (sdk: 30, targetSdk: 30),
        declared: {_background},
      );
      AndroidPermissions.platform = android;
      fake
        ..setStatus(grant.location, PermissionStatus.denied)
        ..onRequest(
          grant.location,
          const RequestResult(
            PermissionStatus.denied,
            dialog: PromptDialog.notShown,
          ),
        );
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
      expect(result.needsSettings, isTrue);
      expect(android.requests, isEmpty);
    },
  );

  test('checks the manifest before asking for location', () async {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 30, targetSdk: 30),
    );
    fake.setStatus(grant.location, PermissionStatus.notDetermined);
    await expectLater(
      androidLocationAlwaysPermissionBackend().request(
        grant.locationAlways,
        null,
      ),
      throwsA(isA<GrantConfigurationException>()),
    );
    expect(fake.requestCount(grant.location), 0);
  });

  group('until location is allowed', () {
    late FakeAndroidPlatform android;

    setUp(
      () => AndroidPermissions.platform = android = FakeAndroidPlatform(
        version: (sdk: 30, targetSdk: 30),
        declared: {_background},
      ),
    );

    test('the status is that of location', () async {
      final backend = androidLocationAlwaysPermissionBackend();
      for (final (location, expected) in const [
        (PermissionStatus.notDetermined, PermissionStatus.notDetermined),
        (PermissionStatus.denied, PermissionStatus.denied),
        (PermissionStatus.granted, PermissionStatus.notDetermined),
        (PermissionStatus.limited, PermissionStatus.notDetermined),
      ]) {
        fake.setStatus(grant.location, location);
        expect(
          await backend.status(grant.locationAlways),
          expected,
          reason: 'location $location',
        );
      }
    });

    test('a decided background state stays', () async {
      final backend = androidLocationAlwaysPermissionBackend();
      fake.setStatus(grant.location, PermissionStatus.denied);
      android.state[_background] = AndroidPermissionState.granted;
      expect(
        await backend.status(grant.locationAlways),
        PermissionStatus.granted,
      );
      fake.setStatus(grant.location, PermissionStatus.granted);
      android.state[_background] = AndroidPermissionState.denied;
      expect(
        await backend.status(grant.locationAlways),
        PermissionStatus.denied,
      );
    });

    test('the rationale asks to explain while location is denied', () async {
      final backend = androidLocationAlwaysPermissionBackend();
      // Android suggests nothing after the user closed the dialog.
      fake.setStatus(grant.location, PermissionStatus.denied);
      expect(await backend.shouldShowRationale(grant.locationAlways), isTrue);
      fake.setStatus(grant.location, PermissionStatus.notDetermined);
      expect(await backend.shouldShowRationale(grant.locationAlways), isFalse);
      fake.setShouldShowRationale(grant.location, true);
      android.rationale = {};
      expect(await backend.shouldShowRationale(grant.locationAlways), isTrue);
      fake.setStatus(grant.location, PermissionStatus.granted);
      expect(await backend.shouldShowRationale(grant.locationAlways), isFalse);
      android.rationale = {_background};
      expect(await backend.shouldShowRationale(grant.locationAlways), isTrue);
    });

    test('ensure() explains before asking for location again', () async {
      fake
        ..setStatus(grant.location, PermissionStatus.denied)
        ..onRequest(
          grant.location,
          const RequestResult(
            PermissionStatus.denied,
            dialog: PromptDialog.shown,
          ),
        );
      final reasons = <ExplainReason>[];
      final status = await _AndroidLocationAlways().ensure(
        explain: (reason) async {
          reasons.add(reason);
          return true;
        },
        openSettings: (_) => fail('offered the settings'),
      );
      expect(status, PermissionStatus.denied);
      expect(reasons, [ExplainReason.afterDenial]);
      expect(fake.requestCount(grant.location), 1);
    });

    test('ensure() offers the settings once Android no longer asks', () async {
      fake
        ..setStatus(grant.location, PermissionStatus.denied)
        ..onRequest(
          grant.location,
          const RequestResult(
            PermissionStatus.denied,
            dialog: PromptDialog.notShown,
          ),
        );
      final steps = <String>[];
      final status = await _AndroidLocationAlways().ensure(
        explain: (reason) async {
          steps.add('explain $reason');
          return true;
        },
        openSettings: (canOpen) async {
          steps.add('openSettings $canOpen');
          return true;
        },
      );
      expect(status, PermissionStatus.denied);
      expect(steps, [
        'explain ${ExplainReason.afterDenial}',
        'openSettings true',
      ]);
      expect(fake.callCount('openAppSettings'), 1);
    });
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

  test('before Android 10 the status and rationale are its own', () async {
    // No status for grant.location on the fake: reading it would throw.
    final android = FakeAndroidPlatform(
      version: (sdk: 28, targetSdk: 28),
      declared: {_fine, _coarse},
    );
    AndroidPermissions.platform = android;
    final backend = androidLocationAlwaysPermissionBackend();
    expect(
      await backend.status(grant.locationAlways),
      PermissionStatus.notDetermined,
    );
    android.state[_fine] = AndroidPermissionState.denied;
    android.state[_coarse] = AndroidPermissionState.denied;
    expect(await backend.status(grant.locationAlways), PermissionStatus.denied);
    expect(await backend.shouldShowRationale(grant.locationAlways), isFalse);
    android.rationale = {_fine};
    expect(await backend.shouldShowRationale(grant.locationAlways), isTrue);
    expect(fake.callCount('status', grant.location), 0);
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

/// `grant.locationAlways` on the Android backend, for `ensure()`; the other
/// permissions, `grant.location` among them, go to the installed fake.
final class _AndroidLocationAlways extends RequestablePermission {
  _AndroidLocationAlways() : super('locationAlways');

  final _backend = androidLocationAlwaysPermissionBackend();

  @override
  PermissionBackend get backend => _backend;

  @override
  PermissionBackend createBackend() => _backend;
}
