import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_battery_optimization/grant_battery_optimization.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.batteryOptimization', () {
    expect(grant.batteryOptimization.name, 'batteryOptimization');
    expect(grant.batteryOptimization, same(grant.batteryOptimization));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.batteryOptimization, PermissionStatus.denied);
    expect(await grant.batteryOptimization.status(), PermissionStatus.denied);
    fake.onOpenSettings(grant.batteryOptimization, PermissionStatus.granted);
    expect(
      await grant.batteryOptimization.openSettings(),
      PermissionStatus.granted,
    );
    expect(await grant.batteryOptimization.status(), PermissionStatus.granted);
  });

  test('requestDirect passes its option', () async {
    fake.onOpenSettings(grant.batteryOptimization, PermissionStatus.granted);
    expect(
      await grant.batteryOptimization.requestDirect(),
      PermissionStatus.granted,
    );
    expect(fake.calls.last.options, const BatteryOptimizationDirect());
  });

  test('requestDirect at the same time asks once', () async {
    fake.onOpenSettings(grant.batteryOptimization, PermissionStatus.denied);
    expect(
      await Future.wait([
        grant.batteryOptimization.requestDirect(),
        grant.batteryOptimization.requestDirect(),
      ]),
      [PermissionStatus.denied, PermissionStatus.denied],
    );
    expect(fake.callCount('openSettings', grant.batteryOptimization), 1);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(
      await grant.batteryOptimization.status(),
      PermissionStatus.unsupported,
    );
  });
}
