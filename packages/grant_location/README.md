# grant_location

Location (while in use) permission for Flutter apps, on iOS, Android and the web. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.location.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_location
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
   ```

4. Web: no setup. The page must be served over HTTPS (or from localhost); otherwise the status is `unsupported`.

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_location/grant_location.dart';

final status = await grant.location.ensure(
  explain: showExplanation, // Your "why the app needs location" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the location.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.location.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| iOS 27.2 (Simulator) | Android 17 (Emulator) |
| --- | --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/location_ios.png" alt="The location dialog on iOS 27.2" width="300"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/location_android.png" alt="The location dialog on Android 17" width="300"> |

For more control, use the steps on their own:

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

- Location while the app is in use. `limited` means the user allowed approximate location only. For location at all times, use `grant_location_always`.
- On Android, `ACCESS_FINE_LOCATION` alone is enough. Android 12 and later, where the user can [allow approximate location only](https://developer.android.com/develop/sensors-and-location/location/permissions/runtime#approximate-request) (`limited`), add `ACCESS_COARSE_LOCATION` to every app that declares it. An app that needs approximate location only declares `ACCESS_COARSE_LOCATION` alone instead; then approximate location is `granted`.
- On iOS, ["Allow Once"](https://developer.apple.com/documentation/corelocation/requesting-authorization-to-use-location-services) reads as usable until the app is no longer in use. Then the status is `notDetermined` again, and `request()` asks again.
- While location is `limited`, `request()` returns it without a dialog on every platform. `requestPrecise()` asks for precise location then: Android 12 and later show the [upgrade dialog](https://developer.android.com/develop/sensors-and-location/location/permissions/runtime#upgrade-to-precise); iOS [asks the user for it for the current session](https://developer.apple.com/documentation/corelocation/cllocationmanager/requesttemporaryfullaccuracyauthorization(withpurposekey:completion:)), with `purposeKey` naming a key of [`NSLocationTemporaryUsageDescriptionDictionary`](https://developer.apple.com/documentation/bundleresources/information-property-list/nslocationtemporaryusagedescriptiondictionary) in Info.plist (required on iOS):

  ```xml
  <key>NSLocationTemporaryUsageDescriptionDictionary</key>
  <dict>
    <key>Navigation</key>
    <string>Explain why the app needs precise location.</string>
  </dict>
  ```

  ```dart
  final result = await grant.location.requestPrecise(purposeKey: 'Navigation');
  ```

  On Android, when the user does not allow precise location there, the result stays `limited`. Android may stop asking after the first decline: a later `requestPrecise()` then shows no dialog and returns `dialog` `notShown`, and only the app's settings can give precise location (`grant.openAppSettings()`).
- `serviceStatus()` tells whether location services are on (`notAvailable` on Android devices without location hardware), and `serviceStatusChanges` reports it now and whenever it changes. `openServiceSettings()` opens the location settings (Android; false on iOS and the web). To ask with the Google Play services dialog, add `grant_location_gms`.
- Android 17 and later have a [system location button](https://developer.android.com/guide/topics/permissions/private-alternatives/location-button) (`USE_LOCATION_BUTTON`, the androidx `locationbutton` library) that gives precise location for one session; this package does not provide it. For apps that target Android 17 (API 37), Google Play [requires the button](https://support.google.com/googleplay/android-developer/answer/17033915) when precise location is needed only for a single task, such as finding places nearby, and a declaration for other uses of `ACCESS_FINE_LOCATION`.
- With `android:usesPermissionFlags="onlyForLocationButton"` on `ACCESS_FINE_LOCATION` (needs compileSdk 37), only the button gives precise location: `request()` asks for approximate location (`limited`), and `requestPrecise()` shows no dialog.
- The browser asks by [reading the current position](https://developer.mozilla.org/en-US/docs/Web/API/Geolocation/getCurrentPosition) once.

## Related packages

- [`grant_location_always`](https://pub.dev/packages/grant_location_always): location while the app is in the background.
- [`grant_location_gms`](https://pub.dev/packages/grant_location_gms): asking to turn on location services with the Google Play services dialog (Android).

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
