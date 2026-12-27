# grant_health

Health data permission for Flutter apps, on iOS and Android. On the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_health
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSHealthShareUsageDescription</key>
   <string>Explain why the app needs it.</string>
   <key>NSHealthUpdateUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. iOS: add the HealthKit capability to the Runner target in Xcode (Signing & Capabilities).

4. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.health.READ_HEART_RATE" />
   <!-- Leave out maxSdkVersion if the app targets an API level below 36. -->
   <uses-permission android:name="android.permission.BODY_SENSORS" android:maxSdkVersion="35" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_health/grant_health.dart';

final status = await grant.health
    .withIosTypes(read: {'HKQuantityTypeIdentifierHeartRate'})
    .ensure(
      explain: showExplanation, // Your "why the app needs health data" dialog.
      openSettings: offerSettings, // Your "open the settings?" dialog.
    );
if (status.isUsable) {
  // Read the health data.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

For more control, use the steps on their own:

```dart
import 'package:grant_health/grant_health.dart';

// iOS reads the status and asks for the types chosen here.
final health = grant.health.withIosTypes(
  read: {'HKQuantityTypeIdentifierHeartRate'},
);
final current = await health.status();
final result = await health.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await health.serviceStatus();
```

## Platform notes

- iOS asks per data type: pass the HealthKit identifiers with `grant.health.withIosTypes(read: ..., write: ...)`. `NSHealthShareUsageDescription` is for reading and `NSHealthUpdateUsageDescription` for writing: add the ones the app uses. iOS does not tell whether the user allowed reading: after asking, the status is `granted` unless a write type was declined. iOS 27 and later also let the user allow limited or full history, which the status does not show either.
- Android asks for the Health Connect permissions (`android.permission.health.*`) the app declares. Before Android 16 (or for apps that target an earlier version) it also asks for `BODY_SENSORS`. Health Connect also needs the app to show its privacy policy: an activity that handles `androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE`, and on Android 14 and later an activity-alias for `android.intent.action.VIEW_PERMISSION_USAGE` with the category `android.intent.category.HEALTH_PERMISSIONS` (see [Health Connect](https://developer.android.com/health-and-fitness/guides/health-connect/develop/get-started)).
- `serviceStatus()` tells whether health data can be used on the device (HealthKit on iOS, Health Connect on Android).
- On iOS, without the HealthKit capability, `status()` and `request()` throw `GrantConfigurationException`: the package checks the app's entitlements first.

## Related packages

- [`grant_motion`](https://pub.dev/packages/grant_motion): steps and activity from the device's sensors, without HealthKit or Health Connect.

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
