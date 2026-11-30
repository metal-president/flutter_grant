import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/testing.dart';
import 'package:grant_notifications/grant_notifications.dart';
import 'package:grant_notifications/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 13+ opens the app notification settings', () async {
    final android = FakeAndroidPlatform(
      declared: {'android.permission.POST_NOTIFICATIONS'},
    )..onOpen = (_) {};
    AndroidPermissions.platform = android;
    final backend = androidNotificationsPermissionBackend();
    expect(
      await backend.openSettings(grant.notifications, null),
      PermissionStatus.notDetermined,
    );
    expect(android.opened, ['android.settings.APP_NOTIFICATION_SETTINGS+app']);
  });

  test('earlier Android opens the same screen', () async {
    var enabled = false;
    final android = FakeAndroidPlatform(version: (sdk: 30, targetSdk: 30))
      ..onOpen = (_) => enabled = true;
    AndroidPermissions.platform = android;
    final backend = androidNotificationsPermissionBackend(
      enabled: () => enabled,
    );
    expect(
      await backend.openSettings(grant.notifications, null),
      PermissionStatus.granted,
    );
  });

  test('iOS reads the status after the settings', () async {
    var code = 2;
    final backend = IosNotificationsBackend(
      readStatus: (done) => done.asFunction<void Function(int)>()(code),
    );
    // Opening the settings needs UIKit; the status read is what returns.
    code = 1;
    expect(await backend.status(grant.notifications), PermissionStatus.granted);
  });

  test('openSettings through the fake', () async {
    final fake = FakeGrant()
      ..setStatus(grant.notifications, PermissionStatus.denied)
      ..onOpenSettings(grant.notifications, PermissionStatus.granted);
    GrantTesting.install(fake);
    addTearDown(GrantTesting.reset);
    expect(await grant.notifications.openSettings(), PermissionStatus.granted);
  });
}
