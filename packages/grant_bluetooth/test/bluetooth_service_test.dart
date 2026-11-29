import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/testing.dart';
import 'package:grant_bluetooth/grant_bluetooth.dart';
import 'package:grant_bluetooth/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('requestServiceEnable shows the system dialog when off', () async {
    var code = 1;
    final android = FakeAndroidPlatform()..activityResult = true;
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(serviceCode: () => code);
    final future = backend.requestServiceEnable(grant.bluetooth);
    code = 0;
    expect(await future, ServiceStatus.enabled);
    expect(android.startedForResult, [
      'android.bluetooth.adapter.action.REQUEST_ENABLE',
    ]);
  });

  test('requestServiceEnable does nothing when already on', () async {
    final android = FakeAndroidPlatform();
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(serviceCode: () => 0);
    expect(
      await backend.requestServiceEnable(grant.bluetooth),
      ServiceStatus.enabled,
    );
    expect(android.startedForResult, isEmpty);
  });

  test('state broadcasts update serviceStatusChanges', () async {
    var code = 0;
    final android = FakeAndroidPlatform();
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(serviceCode: () => code);
    final seen = <ServiceStatus>[];
    final sub = backend.serviceStatusChanges(grant.bluetooth).listen(seen.add);
    await Future<void>.delayed(Duration.zero);
    code = 1;
    android.broadcast('android.bluetooth.adapter.action.STATE_CHANGED');
    await Future<void>.delayed(Duration.zero);
    expect(seen, [ServiceStatus.enabled, ServiceStatus.disabled]);
    await sub.cancel();
    expect(await backend.openServiceSettings(grant.bluetooth), isTrue);
    expect(android.opened, ['android.settings.BLUETOOTH_SETTINGS']);
  });

  test('requestServiceEnable through the fake', () async {
    final fake = FakeGrant()
      ..setServiceStatus(grant.bluetooth, ServiceStatus.disabled)
      ..onRequestServiceEnable(grant.bluetooth, ServiceStatus.enabled);
    GrantTesting.install(fake);
    addTearDown(GrantTesting.reset);
    expect(await grant.bluetooth.requestServiceEnable(), ServiceStatus.enabled);
  });
}
