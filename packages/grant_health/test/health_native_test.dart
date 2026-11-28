import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_health/grant_health.dart';
import 'package:grant_health/src/backend_native.dart';

const _heart = 'android.permission.health.READ_HEART_RATE';
const _steps = 'android.permission.health.READ_STEPS';
const _body = 'android.permission.BODY_SENSORS';

/// A HealthCall that answers [code] and records the types it got.
HealthCall _answer(int code, [List<String>? seen]) => (read, write, done) {
  seen
    ?..add(read)
    ..add(write);
  done.asFunction<void Function(int)>()(code);
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  group('Android permissions', () {
    test('Android 16 apps use the declared health permissions', () {
      AndroidPermissions.platform = FakeAndroidPlatform(
        declared: {_steps, _heart, _body, 'android.permission.CAMERA'},
      );
      expect(androidHealthPermissions((sdk: 36, targetSdk: 36)), [
        _heart,
        _steps,
      ]);
    });

    test('without any, Android 16 suggests a health permission', () {
      AndroidPermissions.platform = FakeAndroidPlatform();
      expect(androidHealthPermissions((sdk: 36, targetSdk: 36)), [_heart]);
    });

    test('Android 14 and 15 add body sensors', () {
      AndroidPermissions.platform = FakeAndroidPlatform(declared: {_heart});
      expect(androidHealthPermissions((sdk: 34, targetSdk: 36)), [
        _body,
        _heart,
      ]);
      expect(androidHealthPermissions((sdk: 36, targetSdk: 35)), [
        _body,
        _heart,
      ]);
    });

    test('earlier versions use body sensors only', () {
      AndroidPermissions.platform = FakeAndroidPlatform(declared: {_heart});
      expect(androidHealthPermissions((sdk: 33, targetSdk: 33)), [_body]);
    });

    test('Health Connect availability is the service status', () async {
      AndroidPermissions.platform = FakeAndroidPlatform();
      expect(
        await androidHealthPermissionBackend(
          healthConnectAvailable: () => false,
        ).serviceStatus(grant.health),
        ServiceStatus.notAvailable,
      );
    });
  });

  group('iOS', () {
    final steps = grant.health.withIosTypes(
      read: {'HKQuantityTypeIdentifierStepCount'},
      write: {'HKQuantityTypeIdentifierBodyMass'},
    );

    test('needs types', () {
      expect(
        () => IosHealthBackend(readStatus: _answer(0)).status(grant.health),
        throwsArgumentError,
      );
    });

    test('passes the types and asks while not determined', () async {
      final seen = <String>[];
      final backend = IosHealthBackend(
        readStatus: _answer(0, seen),
        ask: _answer(1),
      );
      expect(
        await backend.request(steps, null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      expect(seen, [
        'HKQuantityTypeIdentifierStepCount',
        'HKQuantityTypeIdentifierBodyMass',
      ]);
    });

    test('does not ask again', () async {
      var asked = false;
      final backend = IosHealthBackend(
        readStatus: _answer(2),
        ask: (read, write, done) => asked = true,
      );
      expect(
        await backend.request(steps, null),
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.notShown,
        ),
      );
      expect(asked, isFalse);
    });

    test('error codes', () async {
      expect(
        IosHealthBackend(readStatus: _answer(-3)).status(steps),
        throwsArgumentError,
      );
      expect(
        IosHealthBackend(readStatus: _answer(-4)).status(steps),
        throwsA(
          isA<GrantConfigurationException>().having(
            (e) => e.message,
            'message',
            contains('HealthKit'),
          ),
        ),
      );
      expect(
        IosHealthBackend(
          readStatus: _answer(0),
          ask: _answer(-1),
        ).request(steps, null),
        throwsA(isA<GrantConfigurationException>()),
      );
    });

    test('service status', () async {
      expect(
        await IosHealthBackend(available: () => false).serviceStatus(steps),
        ServiceStatus.notAvailable,
      );
    });
  });
}
