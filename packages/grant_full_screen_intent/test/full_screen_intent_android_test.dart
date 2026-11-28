import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_full_screen_intent/grant_full_screen_intent.dart';
import 'package:grant_full_screen_intent/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('opens its settings screen and reads the state on return', () async {
    var allowed = false;
    final android = FakeAndroidPlatform(
      declared: {'android.permission.USE_FULL_SCREEN_INTENT'},
    )..onOpen = (_) => allowed = true;
    AndroidPermissions.platform = android;
    final backend = androidFullScreenIntentPermissionBackend(
      granted: () => allowed,
    );
    expect(
      await backend.status(grant.fullScreenIntent),
      PermissionStatus.denied,
    );
    expect(
      await backend.openSettings(grant.fullScreenIntent, null),
      PermissionStatus.granted,
    );
    expect(android.opened, [
      'android.settings.MANAGE_APP_USE_FULL_SCREEN_INTENT+package',
    ]);
  });

  test('needs the manifest entry', () {
    AndroidPermissions.platform = FakeAndroidPlatform();
    expect(
      () =>
          androidFullScreenIntentPermissionBackend(granted: () => false)
              .status(grant.fullScreenIntent),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('is granted before Android API 34', () async {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 33, targetSdk: 33),
    );
    final backend = androidFullScreenIntentPermissionBackend(
      granted: () => false,
    );
    expect(
      await backend.status(grant.fullScreenIntent),
      PermissionStatus.granted,
    );
  });
}
