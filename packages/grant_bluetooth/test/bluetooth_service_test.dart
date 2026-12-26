import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/testing.dart';
import 'package:grant_bluetooth/grant_bluetooth.dart';
import 'package:grant_bluetooth/src/backend_native.dart';

const _enable = 'android.bluetooth.adapter.action.REQUEST_ENABLE';
const _settings = 'android.settings.BLUETOOTH_SETTINGS';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('requestServiceEnable shows the system dialog when off', () async {
    var code = 1;
    final android = FakeAndroidPlatform()..activityResult = true;
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(serviceCode: () => code);
    final future = backend.requestServiceEnable(grant.bluetooth, null);
    code = 0;
    expect(await future, ServiceEnableResult.enabled);
    expect(android.startedForResult, [_enable]);
  });

  test('accepting the dialog waits until the adapter is on', () async {
    var code = 1;
    final android = FakeAndroidPlatform()..activityResult = true;
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(serviceCode: () => code);
    var done = false;
    final future = backend
        .requestServiceEnable(grant.bluetooth, null)
        .whenComplete(() => done = true);
    await Future<void>.delayed(Duration.zero);
    expect(done, isFalse);
    code = 0;
    android.broadcast('android.bluetooth.adapter.action.STATE_CHANGED');
    expect(await future, ServiceEnableResult.enabled);
  });

  test('accepting the dialog gives up waiting after the timeout', () async {
    final android = FakeAndroidPlatform()..activityResult = true;
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(
      serviceCode: () => 1,
      turnOnTimeout: Duration.zero,
    );
    expect(
      await backend.requestServiceEnable(grant.bluetooth, null),
      ServiceEnableResult.enabled,
    );
  });

  test('declining the dialog', () async {
    final android = FakeAndroidPlatform()..activityResult = false;
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(serviceCode: () => 1);
    expect(
      await backend.requestServiceEnable(grant.bluetooth, null),
      ServiceEnableResult.declined,
    );
  });

  test('the activity going away during the dialog', () async {
    final android = FakeAndroidPlatform()..activityResult = null;
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(serviceCode: () => 1);
    expect(
      await backend.requestServiceEnable(grant.bluetooth, null),
      ServiceEnableResult.notShown,
    );
  });

  test('without the dialog the settings open instead', () async {
    var code = 1;
    final android = FakeAndroidPlatform()..canStartForResult = false;
    AndroidPermissions.platform = android;
    final backend = androidBluetoothPermissionBackend(serviceCode: () => code);
    expect(
      await backend.requestServiceEnable(grant.bluetooth, null),
      ServiceEnableResult.settingsOpened,
    );
    expect(android.opened, [_settings]);

    android.onOpen = (_) => code = 0;
    expect(
      await backend.requestServiceEnable(grant.bluetooth, null),
      ServiceEnableResult.enabled,
    );

    code = 1;
    android
      ..canOpen = false
      ..canOpenAppPage = true;
    // The app's page is no substitute for the Bluetooth settings.
    expect(
      await backend.requestServiceEnable(grant.bluetooth, null),
      ServiceEnableResult.notShown,
    );
    expect(android.opened.last, _settings);
  });

  test('requestServiceEnable does nothing when already on or absent', () async {
    final android = FakeAndroidPlatform();
    AndroidPermissions.platform = android;
    expect(
      await androidBluetoothPermissionBackend(serviceCode: () => 0)
          .requestServiceEnable(grant.bluetooth, null),
      ServiceEnableResult.enabled,
    );
    expect(
      await androidBluetoothPermissionBackend(serviceCode: () => 2)
          .requestServiceEnable(grant.bluetooth, null),
      ServiceEnableResult.notAvailable,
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
    expect(android.opened, [_settings]);
  });

  test('requestServiceEnable at the same time asks once', () async {
    final fake = FakeGrant()
      ..onRequestServiceEnable(grant.bluetooth, ServiceEnableResult.declined);
    GrantTesting.install(fake);
    addTearDown(GrantTesting.reset);
    expect(
      await Future.wait([
        grant.bluetooth.requestServiceEnable(),
        grant.bluetooth.requestServiceEnable(),
      ]),
      [ServiceEnableResult.declined, ServiceEnableResult.declined],
    );
    expect(fake.callCount('requestServiceEnable', grant.bluetooth), 1);
  });

  test('requestServiceEnable through the fake', () async {
    final fake = FakeGrant()
      ..setServiceStatus(grant.bluetooth, ServiceStatus.disabled)
      ..onRequestServiceEnable(grant.bluetooth, ServiceEnableResult.enabled);
    GrantTesting.install(fake);
    addTearDown(GrantTesting.reset);
    expect(
      await grant.bluetooth.requestServiceEnable(),
      ServiceEnableResult.enabled,
    );
    expect(await grant.bluetooth.serviceStatus(), ServiceStatus.enabled);
  });
}
