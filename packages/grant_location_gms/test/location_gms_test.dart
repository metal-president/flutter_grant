import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_location_gms/grant_location_gms.dart';
import 'package:grant_location_gms/src/enabler_native.dart';

/// Location settings where the user leaves location in the state [after].
final class _Settings extends FakeGrant {
  _Settings(this.after);

  final ServiceStatus after;

  @override
  Future<bool> openServiceSettings(Permission permission) async {
    final opened = await super.openServiceSettings(permission);
    if (opened) setServiceStatus(permission, after);
    return opened;
  }
}

Future<ServiceEnableResult> _resolve(
  String result, {
  ServiceStatus before = ServiceStatus.disabled,
  ServiceStatus afterSettings = ServiceStatus.disabled,
  bool settingsOpen = true,
}) {
  GrantTesting.install(
    _Settings(afterSettings)
      ..setServiceStatus(grant.location, before)
      ..onOpenServiceSettings(grant.location, settingsOpen),
  );
  return resolveServiceEnable(result, grant.location);
}

/// A dialog that a test leaves open.
final class _NeverEnds extends FakeGrant {
  @override
  Future<ServiceEnableResult> requestServiceEnable(
    Permission permission,
    Object? options,
  ) => Completer<ServiceEnableResult>().future;
}

void main() {
  group('resolveServiceEnable', () {
    tearDown(GrantTesting.reset);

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

    test('without Play Services the settings stay closed while location '
        'is on', () async {
      final fake = FakeGrant()
        ..setServiceStatus(grant.location, ServiceStatus.enabled)
        ..onOpenServiceSettings(grant.location, true);
      GrantTesting.install(fake);
      expect(
        await resolveServiceEnable('unavailable', grant.location),
        ServiceEnableResult.enabled,
      );
      expect(fake.callCount('openServiceSettings'), 0);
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

    test('calls at the same time open the settings once', () async {
      final fake = _Settings(ServiceStatus.enabled)
        ..setServiceStatus(grant.location, ServiceStatus.disabled)
        ..onOpenServiceSettings(grant.location, true);
      GrantTesting.install(fake);
      expect(
        await Future.wait([
          resolveServiceEnable('unavailable', grant.location),
          resolveServiceEnable('unavailable', grant.location),
        ]),
        everyElement(ServiceEnableResult.enabled),
      );
      expect(fake.callCount('openServiceSettings', grant.location), 1);
      // A call after the last one ended opens them again.
      fake.setServiceStatus(grant.location, ServiceStatus.disabled);
      await resolveServiceEnable('unavailable', grant.location);
      expect(fake.callCount('openServiceSettings', grant.location), 2);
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

    test('calls at the same time ask once, as on a device', () async {
      fake.onRequestServiceEnable(grant.location, ServiceEnableResult.declined);
      expect(
        await Future.wait([
          grant.location.requestServiceEnable(),
          grant.location.requestServiceEnable(),
          grant.location.requestServiceEnable(highAccuracy: true),
        ]),
        everyElement(ServiceEnableResult.declined),
      );
      expect(fake.callCount('requestServiceEnable', grant.location), 1);
      // A call after the last one ended asks again.
      await grant.location.requestServiceEnable();
      expect(fake.callCount('requestServiceEnable', grant.location), 2);
    });

    test('a call left open does not reach the next fake', () async {
      GrantTesting.install(_NeverEnds());
      grant.location.requestServiceEnable().ignore();
      GrantTesting.install(fake);
      fake.onRequestServiceEnable(grant.location, ServiceEnableResult.enabled);
      expect(
        await grant.location.requestServiceEnable(),
        ServiceEnableResult.enabled,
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
