import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_battery_optimization/grant_battery_optimization.dart';
import 'package:grant_battery_optimization/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('opens its settings screen and reads the state on return', () async {
    var allowed = false;
    final android = FakeAndroidPlatform(declared: {})
      ..onOpen = (_) => allowed = true;
    AndroidPermissions.platform = android;
    final backend = androidBatteryOptimizationPermissionBackend(
      granted: () => allowed,
    );
    expect(
      await backend.status(grant.batteryOptimization),
      PermissionStatus.denied,
    );
    expect(
      await backend.openSettings(grant.batteryOptimization, null),
      PermissionStatus.granted,
    );
    expect(android.opened, [
      'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
    ]);
  });

  test('the direct dialog needs its manifest entry', () {
    AndroidPermissions.platform = FakeAndroidPlatform();
    expect(
      () => androidBatteryOptimizationPermissionBackend(granted: () => false)
          .openSettings(
            grant.batteryOptimization,
            const BatteryOptimizationDirect(),
          ),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('the direct dialog opens with the package', () async {
    var allowed = false;
    final android = FakeAndroidPlatform(
      declared: {'android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS'},
    )..onOpen = (_) => allowed = true;
    AndroidPermissions.platform = android;
    final backend = androidBatteryOptimizationPermissionBackend(
      granted: () => allowed,
    );
    expect(
      await backend.openSettings(
        grant.batteryOptimization,
        const BatteryOptimizationDirect(),
      ),
      PermissionStatus.granted,
    );
    expect(android.opened, [
      'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS+package',
    ]);
    // Already exempt: nothing opens.
    await backend.openSettings(
      grant.batteryOptimization,
      const BatteryOptimizationDirect(),
    );
    expect(android.opened, hasLength(1));
  });
}
