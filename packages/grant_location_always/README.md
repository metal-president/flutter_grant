# grant_location_always

Location at all times (background location) permission for Flutter apps, on iOS and Android. On the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.locationAlways.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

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
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_location_always/grant_location_always.dart';

final status = await grant.locationAlways.ensure(
  explain: showExplanation, // Your "why the app needs location at all times" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the location in the background.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.locationAlways.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| iOS 27.2 (Simulator) | Android 17 (Emulator) |
| --- | --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/locationAlways_ios.png" alt="The location at all times dialog on iOS 27.2" width="300"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/locationAlways_android.png" alt="The location at all times dialog on Android 17" width="300"> |

The images show the first step: the system first asks about location while the app is in use, and about all the time after that.

For more control, use the steps on their own:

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

## Platform notes

- Re-exports `grant_location`, so `grant.location` is available too.
- On Android, `ACCESS_FINE_LOCATION` alone is enough, as for `grant_location`. An app that needs approximate location only declares `ACCESS_COARSE_LOCATION` alone instead.
- On Android 10 and later the request first asks for location while in use if needed, then for background location (Android 11 and later [show a settings screen](https://developer.android.com/develop/sensors-and-location/location/permissions/background) for that step). Google recommends [asking for `grant.location` first](https://developer.android.com/develop/sensors-and-location/location/permissions/runtime) and [explaining why the app needs background access](https://developer.android.com/develop/sensors-and-location/location/permissions/background) before calling this.
- On Android 10 and later, until location while in use is allowed, the status is that of `grant.location`: once the user declines location, the status reads `denied`, and the next request asks for location again. When Android no longer asks, the request reports it with `needsSettings`, and `ensure()` offers the settings.
- On Android 10 and later, `shouldShowRationale()` is true while location is `denied`, also where Android suggests nothing, as after the user closed the dialog. So `ensure()` explains before every request that asks for location again, as Google Play [asks of apps that use background location](https://support.google.com/googleplay/android-developer/answer/9799150): a prominent disclosure before the location dialog. Once Android no longer asks, `ensure()` explains, then offers the settings.
- `serviceStatus()`, `serviceStatusChanges` and `openServiceSettings()` follow location services, the same switch as for `grant.location`. To ask with the Google Play services dialog, add `grant_location_gms` and call `grant.location.requestServiceEnable()`.
- On iOS, asking from `notDetermined` shows the "while in use" dialog. "Allow While Using App" there can grant always access provisionally (`granted`, as on iOS 27.2), although the settings show "While Using the App": iOS later asks the user on its own whether to keep it, and the status turns `denied` if they keep "while in use" only (`statusChanges` reports it). Without a provisional grant, the status stays `notDetermined` (with `dialog` `shown`), and a later request asks about always access. To show the "always" choice right away, request `grant.location` first, then `grant.locationAlways` when the app needs it.
- On iOS, the app can ask about always access once. After that, "while in use" reads as `denied`, and `request()` shows nothing (`needsSettings`). During "Allow Once" the status reads `notDetermined`, but iOS ignores requests for always access: after a request it reads `denied` until that permission ends, and `notDetermined` again after that.
- On iOS 27, the dialog that asks about always access does not make the app inactive, so a request from "while in use" cannot tell whether it showed: after 2 seconds it returns `dialog` `unknown`, and `statusChanges` reports the answer. From then on the status reads `denied` unless the user allows always, so the next request shows nothing (`needsSettings`).

## Related packages

- [`grant_location`](https://pub.dev/packages/grant_location): location while the app is in use (`grant.location`), which this package re-exports.
- [`grant_location_gms`](https://pub.dev/packages/grant_location_gms): asking to turn on location services with the Google Play services dialog (Android).
- [`grant_battery_optimization`](https://pub.dev/packages/grant_battery_optimization): exempting the app from battery optimization, for background work that must not be delayed (Android).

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
