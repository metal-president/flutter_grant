import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_notifications/grant_notifications.dart';
import 'package:grant_notifications/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 33 (target 33) asks for the declared permissions', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 33),
      declared: {'android.permission.POST_NOTIFICATIONS'},
    )..grantOnRequest = {'android.permission.POST_NOTIFICATIONS'};
    AndroidPermissions.platform = android;
    final backend = androidNotificationsPermissionBackend();
    expect(
      await backend.status(grant.notifications),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.notifications, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, ['android.permission.POST_NOTIFICATIONS']);
    expect(await backend.status(grant.notifications), PermissionStatus.granted);
  });

  test('Android 33 (target 33) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 33),
    );
    expect(
      () => androidNotificationsPermissionBackend().status(grant.notifications),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('without the runtime permission, the settings decide', () async {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 32),
    );
    var enabled = false;
    final backend = androidNotificationsPermissionBackend(
      enabled: () => enabled,
    );
    expect(await backend.status(grant.notifications), PermissionStatus.denied);
    enabled = true;
    expect(
      await backend.request(grant.notifications, null),
      const RequestResult(
        PermissionStatus.granted,
        dialog: PromptDialog.notShown,
      ),
    );
  });
}
