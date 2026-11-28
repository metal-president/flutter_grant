import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_install_packages/grant_install_packages.dart';
import 'package:grant_install_packages/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('opens its settings screen and reads the state on return', () async {
    var allowed = false;
    final android = FakeAndroidPlatform(
      declared: {'android.permission.REQUEST_INSTALL_PACKAGES'},
    )..onOpen = (_) => allowed = true;
    AndroidPermissions.platform = android;
    final backend = androidInstallPackagesPermissionBackend(
      granted: () => allowed,
    );
    expect(
      await backend.status(grant.installPackages),
      PermissionStatus.denied,
    );
    expect(
      await backend.openSettings(grant.installPackages, null),
      PermissionStatus.granted,
    );
    expect(android.opened, [
      'android.settings.MANAGE_UNKNOWN_APP_SOURCES+package',
    ]);
  });

  test('needs the manifest entry', () {
    AndroidPermissions.platform = FakeAndroidPlatform();
    expect(
      () =>
          androidInstallPackagesPermissionBackend(granted: () => false)
              .status(grant.installPackages),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('is granted before Android API 26', () async {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 25, targetSdk: 25),
    );
    final backend = androidInstallPackagesPermissionBackend(
      granted: () => false,
    );
    expect(
      await backend.status(grant.installPackages),
      PermissionStatus.granted,
    );
  });
}
