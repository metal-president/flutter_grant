import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_exact_alarm/grant_exact_alarm.dart';
import 'package:grant_exact_alarm/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('opens its settings screen and reads the state on return', () async {
    var allowed = false;
    final android = FakeAndroidPlatform(
      declared: {'android.permission.SCHEDULE_EXACT_ALARM'},
    )..onOpen = (_) => allowed = true;
    AndroidPermissions.platform = android;
    final backend = androidExactAlarmPermissionBackend(granted: () => allowed);
    expect(await backend.status(grant.exactAlarm), PermissionStatus.denied);
    expect(
      await backend.openSettings(grant.exactAlarm, null),
      PermissionStatus.granted,
    );
    expect(android.opened, [
      'android.settings.REQUEST_SCHEDULE_EXACT_ALARM+package',
    ]);
  });

  test('needs the manifest entry', () {
    AndroidPermissions.platform = FakeAndroidPlatform();
    expect(
      () =>
          androidExactAlarmPermissionBackend(granted: () => false)
              .status(grant.exactAlarm),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('is granted before Android API 31', () async {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 30, targetSdk: 30),
    );
    final backend = androidExactAlarmPermissionBackend(granted: () => false);
    expect(await backend.status(grant.exactAlarm), PermissionStatus.granted);
  });
}
