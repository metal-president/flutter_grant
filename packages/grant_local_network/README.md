# grant_local_network

Local network permission for Flutter apps, on iOS and Android. On the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.localNetwork.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_local_network
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSLocalNetworkUsageDescription</key>
   <string>Explain why the app needs it.</string>
   <key>NSBonjourServices</key>
   <array>
     <string>_myapp._tcp</string>
   </array>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <!-- Only if the app targets API 37 or later. -->
   <uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_local_network/grant_local_network.dart';

final status = await grant.localNetwork.ensure(
  explain: showExplanation, // Your "why the app needs the local network" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use the local network.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.localNetwork.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

For more control, use the steps on their own:

```dart
import 'package:grant_local_network/grant_local_network.dart';

final current = await grant.localNetwork.status();
final result = await grant.localNetwork.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- iOS has no API for this permission. The request advertises and looks for a Bonjour service of the app, which shows the dialog the first time. The answer is kept in a file left out of backups, so a new device starts from `notDetermined`.
- `status()` is `notDetermined` until the app has asked in this installation, and afterwards returns the answer of the last request. A change the user makes in the settings shows only after the next `request()`, which always checks again (without a dialog once answered), and `statusChanges` does not see it.
- Replace `_myapp._tcp` in `NSBonjourServices` with a service type of the app; the request uses the first entry.
- Android 17 and later ask for `ACCESS_LOCAL_NETWORK` when the app targets Android 17; earlier versions need no runtime permission and report `granted`.

## Related packages

- [`grant_bluetooth`](https://pub.dev/packages/grant_bluetooth): Bluetooth devices nearby, in the same "Nearby devices" permission group on Android.
- [`grant_nearby_wifi`](https://pub.dev/packages/grant_nearby_wifi): Wi-Fi devices nearby, in the same group (Android).

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_local_network/grant_local_network.dart';

final fake = FakeGrant()..setStatus(grant.localNetwork, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
