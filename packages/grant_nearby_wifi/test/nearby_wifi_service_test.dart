import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';
import 'package:grant_nearby_wifi/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Wi-Fi state broadcasts update serviceStatusChanges', () async {
    var code = 0;
    final android = FakeAndroidPlatform();
    AndroidPermissions.platform = android;
    final backend = androidNearbyWifiPermissionBackend(serviceCode: () => code);
    final seen = <ServiceStatus>[];
    final sub = backend.serviceStatusChanges(grant.nearbyWifi).listen(seen.add);
    await Future<void>.delayed(Duration.zero);
    code = 1;
    android.broadcast('android.net.wifi.WIFI_STATE_CHANGED');
    await Future<void>.delayed(Duration.zero);
    expect(seen, [ServiceStatus.enabled, ServiceStatus.disabled]);
    await sub.cancel();
    expect(await backend.openServiceSettings(grant.nearbyWifi), isTrue);
    expect(android.opened, ['android.settings.WIFI_SETTINGS']);
  });
}
