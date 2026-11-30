import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_location_gms/grant_location_gms.dart';
import 'package:grant_location_gms/src/enabler_native.dart';

Future<ServiceEnableResult> _resolve(
  String result, {
  ServiceStatus before = ServiceStatus.disabled,
  ServiceStatus afterSettings = ServiceStatus.disabled,
  bool settingsOpen = true,
}) {
  var opened = false;
  return resolveServiceEnable(
    result,
    readStatus: () async => opened ? afterSettings : before,
    openSettings: () async => opened = settingsOpen,
  );
}

void main() {
  group('resolveServiceEnable', () {
    test('on is enabled', () async {
      expect(await _resolve('on'), ServiceEnableResult.enabled);
    });

    test('off is declined unless location is on anyway', () async {
      expect(await _resolve('off'), ServiceEnableResult.declined);
      expect(
        await _resolve('off', before: ServiceStatus.enabled),
        ServiceEnableResult.enabled,
      );
    });

    test('a device that cannot turn location on is not available', () async {
      expect(await _resolve('cannot'), ServiceEnableResult.notAvailable);
    });

    test('nothing shown is notShown unless location is on', () async {
      expect(await _resolve('notshown'), ServiceEnableResult.notShown);
      expect(
        await _resolve('notshown', before: ServiceStatus.enabled),
        ServiceEnableResult.enabled,
      );
    });

    test('without Play Services the settings decide', () async {
      expect(await _resolve('unavailable'), ServiceEnableResult.settingsOpened);
      expect(
        await _resolve('unavailable', afterSettings: ServiceStatus.enabled),
        ServiceEnableResult.enabled,
      );
    });

    test('an unexpected failure throws', () {
      expect(_resolve('e:boom'), throwsA(isA<GrantException>()));
    });

    test('without a settings screen it is not available', () async {
      expect(
        await _resolve('unavailable', settingsOpen: false),
        ServiceEnableResult.notAvailable,
      );
    });
  });

  group('with a fake', () {
    late FakeGrant fake;
    setUp(() => GrantTesting.install(fake = FakeGrant()));
    tearDown(GrantTesting.reset);

    test('returns the result set for it', () async {
      for (final result in ServiceEnableResult.values) {
        fake.onRequestServiceEnable(grant.location, result);
        expect(await grant.location.requestServiceEnable(), result);
      }
      expect(fake.callCount('requestServiceEnable', grant.location), 6);
      await grant.location.requestServiceEnable(highAccuracy: true);
      expect(
        fake.calls.last.options,
        const LocationServiceEnableOptions(highAccuracy: true),
      );
    });

    test('without a result it fails clearly', () {
      expect(grant.location.requestServiceEnable(), throwsStateError);
    });
  });

  test('off Android it is unsupported', () async {
    expect(
      await grant.location.requestServiceEnable(),
      ServiceEnableResult.unsupported,
    );
  });
}
