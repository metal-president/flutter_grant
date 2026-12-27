# grant_nearby_wifi

Nearby Wi-Fi devices permission for Flutter apps, on Android. On iOS and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.nearbyWifi.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_nearby_wifi
   ```

2. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.NEARBY_WIFI_DEVICES" android:usesPermissionFlags="neverForLocation" />
   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="32" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';

final status = await grant.nearbyWifi.ensure(
  explain: showExplanation, // Your "why the app needs nearby Wi-Fi devices" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Find nearby Wi-Fi devices.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.nearbyWifi.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| Android 17 (Emulator) |
| --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/nearbyWifi_android.png" alt="The nearby Wi-Fi devices dialog on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';

final current = await grant.nearbyWifi.status();
final result = await grant.nearbyWifi.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.nearbyWifi.serviceStatus();
```

## Platform notes

- Android 12 and earlier use [precise location for Wi-Fi scans](https://developer.android.com/develop/connectivity/wifi/wifi-permissions#location-permission-sometimes-required), so the request asks for that there. On Android 12 and 12L it also asks for approximate location (`ACCESS_COARSE_LOCATION`), since [some releases of Android 12 ignore a request for precise location alone](https://developer.android.com/develop/sensors-and-location/location/permissions/runtime#approximate-request). Android adds that permission to every app that declares `ACCESS_FINE_LOCATION`, so the setup above needs no line for it. The status is granted only once precise location is allowed. If the user does not allow precise location, the result is `denied`, and once Android stops asking, `needsSettings` is true.
- The setup above marks `NEARBY_WIFI_DEVICES` with [`neverForLocation`](https://developer.android.com/develop/connectivity/wifi/wifi-permissions#assert-never-for-location): the app does not derive the device's location from Wi-Fi APIs. Wi-Fi scans (`WifiManager.startScan()` and `getScanResults()`) [need precise location](https://developer.android.com/develop/connectivity/wifi/wifi-permissions#location-permission-sometimes-required) (`ACCESS_FINE_LOCATION`) on Android 13 and later too: use `grant_location`, and declare `ACCESS_FINE_LOCATION` without `android:maxSdkVersion`, in place of the location line above.
- `serviceStatus()` tells whether Wi-Fi is on, and `serviceStatusChanges` reports changes. `openServiceSettings()` opens the Wi-Fi settings.

## Related packages

- [`grant_bluetooth`](https://pub.dev/packages/grant_bluetooth): Bluetooth devices nearby, in the same "Nearby devices" permission group.
- [`grant_local_network`](https://pub.dev/packages/grant_local_network): devices on the local network, in the same group on Android 17 and later.
- [`grant_location`](https://pub.dev/packages/grant_location): Wi-Fi scans need precise location, on Android 13 and later too.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';

final fake = FakeGrant()..setStatus(grant.nearbyWifi, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
