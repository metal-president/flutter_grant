# grant_location

Location permission for Flutter apps, on iOS, Android and the web. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** `request()` shows the system dialog when the system still can, and tells whether it was shown.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.3.x. Breaking changes come with a new minor version (0.4.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_location
   ```

2. iOS: add to `ios/Runner/Info.plist`. iOS ends an app that asks without the usage description.

   ```xml
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
   <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
   ```

4. Web: no setup. The page must be served over HTTPS (or from localhost); otherwise the status is `unsupported`.

To check the setup of an app, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) as a dev dependency and run `dart run grant_doctor`.

## Usage

```dart
import 'package:grant_location/grant_location.dart';

final current = await grant.location.status();
final result = await grant.location.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.location.serviceStatus();
```

## Platform notes

- Location while the app is in use. `limited` means approximate location only (when the app also asks for precise location).
- While location is `limited`, `request()` returns it without a dialog on every platform. `requestPrecise()` asks for precise location then: Android 12 and later show the upgrade dialog; iOS asks the user for it for the current session, with `purposeKey` naming a key of `NSLocationTemporaryUsageDescriptionDictionary` in Info.plist (required on iOS).
- `serviceStatus()` tells whether location services are on (`notAvailable` on Android devices without location hardware), and `serviceStatusChanges` reports it now and whenever it changes. `openServiceSettings()` opens the location settings (Android; false on iOS and the web). To ask with the Google Play services dialog, add `grant_location_gms`.
- The browser asks by reading the current position once.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_location/grant_location.dart';

final fake = FakeGrant()..setStatus(grant.location, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
