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

/// The answer when Play Services return [result].
Future<ServiceEnableResult> _ask(
  String result, {
  ServiceStatus before = ServiceStatus.disabled,
  ServiceStatus afterSettings = ServiceStatus.disabled,
  bool settingsOpen = true,
  bool highAccuracy = false,
}) {
  GrantTesting.install(
    _Settings(afterSettings)
      ..setServiceStatus(grant.location, before)
      ..onOpenServiceSettings(grant.location, settingsOpen),
  );
  return askToEnable(
    grant.location,
    (_) async => result,
    highAccuracy: highAccuracy,
  );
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
  group('askToEnable', () {
    tearDown(GrantTesting.reset);

    test('on is enabled', () async {
      expect(await _ask('on'), ServiceEnableResult.enabled);
    });

    test('off is declined', () async {
      expect(await _ask('off'), ServiceEnableResult.declined);
    });

    test('a device that cannot turn location on is not available', () async {
      expect(await _ask('cannot'), ServiceEnableResult.notAvailable);
    });

    test('nothing shown is notShown', () async {
      expect(await _ask('notshown'), ServiceEnableResult.notShown);
    });

    test('without Play Services the settings decide', () async {
      expect(await _ask('unavailable'), ServiceEnableResult.settingsOpened);
      expect(
        await _ask('unavailable', afterSettings: ServiceStatus.enabled),
        ServiceEnableResult.enabled,
      );
    });

    test('an unexpected failure throws', () {
      expect(_ask('e:boom'), throwsA(isA<GrantException>()));
    });

    test('without a settings screen it is not available', () async {
      expect(
        await _ask('unavailable', settingsOpen: false),
        ServiceEnableResult.notAvailable,
      );
    });

    test('without location hardware it does not ask', () async {
      expect(
        await _ask('on', before: ServiceStatus.notAvailable),
        ServiceEnableResult.notAvailable,
      );
    });

    test('while location is on, only highAccuracy asks', () async {
      GrantTesting.install(
        FakeGrant()..setServiceStatus(grant.location, ServiceStatus.enabled),
      );
      final asked = <bool>[];
      Future<String> request(bool highAccuracy) async {
        asked.add(highAccuracy);
        return 'on';
      }

      await askToEnable(grant.location, request);
      expect(asked, isEmpty);
      await askToEnable(grant.location, request, highAccuracy: true);
      expect(asked, [true]);
    });

    test('while location is on, every answer is enabled', () async {
      // With "unavailable" too: the settings, which would turn it off here,
      // stay closed.
      for (final result in ['on', 'off', 'cannot', 'notshown', 'unavailable']) {
        expect(
          await _ask(result, before: ServiceStatus.enabled, highAccuracy: true),
          ServiceEnableResult.enabled,
          reason: result,
        );
      }
    });

    test('calls at the same time open the settings once', () async {
      final fake = _Settings(ServiceStatus.disabled)
        ..setServiceStatus(grant.location, ServiceStatus.disabled)
        ..onOpenServiceSettings(grant.location, true);
      GrantTesting.install(fake);
      Future<ServiceEnableResult> ask() =>
          askToEnable(grant.location, (_) async => 'unavailable');
      expect(
        await Future.wait([ask(), ask()]),
        everyElement(ServiceEnableResult.settingsOpened),
      );
      expect(fake.callCount('openServiceSettings', grant.location), 1);
      // A call after the last one ended opens them again.
      await ask();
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
