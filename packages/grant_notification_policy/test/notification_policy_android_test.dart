import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_notification_policy/grant_notification_policy.dart';
import 'package:grant_notification_policy/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('opens its settings screen and reads the state on return', () async {
    var allowed = false;
    final android = FakeAndroidPlatform(
      declared: {'android.permission.ACCESS_NOTIFICATION_POLICY'},
    )..onOpen = (_) => allowed = true;
    AndroidPermissions.platform = android;
    final backend = androidNotificationPolicyPermissionBackend(
      granted: () => allowed,
    );
    expect(
      await backend.status(grant.notificationPolicy),
      PermissionStatus.denied,
    );
    expect(
      await backend.openSettings(grant.notificationPolicy, null),
      PermissionStatus.granted,
    );
    expect(android.opened, [
      'android.settings.NOTIFICATION_POLICY_ACCESS_SETTINGS',
    ]);
  });

  test('needs the manifest entry', () {
    AndroidPermissions.platform = FakeAndroidPlatform();
    expect(
      () =>
          androidNotificationPolicyPermissionBackend(granted: () => false)
              .status(grant.notificationPolicy),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
