# grant_health

Health data permission for Flutter apps, on iOS and Android. On the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** `request()` shows the system dialog when the system still can, and tells whether it was shown.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** in development, not published yet. The first release will be
> 0.1.0.

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_health
   ```

2. iOS: add to `ios/Runner/Info.plist`. iOS ends an app that asks without the usage description.

   ```xml
   <key>NSHealthShareUsageDescription</key>
   <string>Explain why the app needs it.</string>
   <key>NSHealthUpdateUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.health.READ_HEART_RATE" />
   <uses-permission android:name="android.permission.BODY_SENSORS" android:maxSdkVersion="35" />
   ```

## Usage

```dart
import 'package:grant_health/grant_health.dart';

final current = await grant.health.status();
final result = await grant.health
    .withIosTypes(read: {'HKQuantityTypeIdentifierStepCount'})
    .request();
if (result.status == PermissionStatus.denied &&
    result.dialog == PromptDialog.notShown) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.health.serviceStatus();
```

## Platform notes

- iOS asks per data type: pass the HealthKit identifiers with `grant.health.withIosTypes(read: ..., write: ...)`. The app needs the HealthKit capability. iOS does not tell whether the user allowed reading: after asking, the status is `granted` unless a write type was declined.
- Android asks for the Health Connect permissions (`android.permission.health.*`) the app declares. Before Android 16 (or for apps that target an earlier version) it also asks for `BODY_SENSORS`. Health Connect also needs the privacy policy activity described in its documentation.
- `serviceStatus()` tells whether health data can be used on the device (HealthKit on iOS, Health Connect on Android).

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_health/grant_health.dart';

final fake = FakeGrant()..setStatus(grant.health, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
