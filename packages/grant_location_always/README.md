# grant_location_always

Location at all times (background location) permission for Flutter apps, on iOS and Android. On the web the status is `unsupported`. Part of the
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
   flutter pub add grant_location_always
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
   <string>Explain why the app needs it.</string>
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
   <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_location_always/grant_location_always.dart';

final current = await grant.locationAlways.status();
final result = await grant.locationAlways.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.locationAlways.serviceStatus();
```

To explain the permission, ask for it and offer the settings in one call, use `ensure()`: see [grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call).

## Platform notes

- Re-exports `grant_location`, so `grant.location` is available too.
- On Android 10 and later the request first asks for location while in use if needed, then for background location (Android 11 and later show a settings screen for that step). Google recommends asking for `grant.location` first and explaining why the app needs background access before calling this.
- `serviceStatus()`, `serviceStatusChanges` and `openServiceSettings()` follow location services, the same switch as for `grant.location`. To ask with the Google Play services dialog, add `grant_location_gms` and call `grant.location.requestServiceEnable()`.
- On iOS, asking from `notDetermined` first shows the "while in use" dialog. If the user chooses it, the status stays `notDetermined` (with `dialog` `shown`), and a later request asks about always access once. iOS 27.2 instead grants always access provisionally (`granted`) and asks the user about it later on its own.
- On iOS 27, the dialog that asks about always access does not make the app inactive, so a request from "while in use" cannot tell whether it showed: after 2 seconds it returns `dialog` `unknown`, and `statusChanges` reports the answer.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_location_always/grant_location_always.dart';

final fake = FakeGrant()..setStatus(grant.locationAlways, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
