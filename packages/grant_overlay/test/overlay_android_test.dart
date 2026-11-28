import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_overlay/grant_overlay.dart';
import 'package:grant_overlay/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('opens its settings screen and reads the state on return', () async {
    var allowed = false;
    final android = FakeAndroidPlatform(
      declared: {'android.permission.SYSTEM_ALERT_WINDOW'},
    )..onOpen = (_) => allowed = true;
    AndroidPermissions.platform = android;
    final backend = androidOverlayPermissionBackend(granted: () => allowed);
    expect(await backend.status(grant.overlay), PermissionStatus.denied);
    expect(
      await backend.openSettings(grant.overlay, null),
      PermissionStatus.granted,
    );
    expect(android.opened, [
      'android.settings.action.MANAGE_OVERLAY_PERMISSION+package',
    ]);
  });

  test('needs the manifest entry', () {
    AndroidPermissions.platform = FakeAndroidPlatform();
    expect(
      () =>
          androidOverlayPermissionBackend(granted: () => false)
              .status(grant.overlay),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
