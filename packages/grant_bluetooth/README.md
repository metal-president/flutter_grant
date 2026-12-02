# grant_bluetooth

Bluetooth permission for Flutter apps, on iOS and Android. On the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.bluetooth.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.3.x. Breaking changes come with a new minor version (0.4.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_bluetooth
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSBluetoothAlwaysUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.BLUETOOTH_SCAN" />
   <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
   <uses-permission android:name="android.permission.BLUETOOTH_ADVERTISE" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_bluetooth/grant_bluetooth.dart';

final status = await grant.bluetooth.ensure(
  explain: showExplanation, // Your "why the app needs Bluetooth" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use Bluetooth.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs: each
returns a `Future<bool>`, whether to go on. This one call reads the status,
shows your explanation, asks with the system dialog and, when only the
settings can change it, offers to open them and reads the status again once
the user is back. Leave out a callback to skip that step, or both for a
plain `grant.bluetooth.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| Android 17 (Emulator) |
| --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/bluetooth_android.png" alt="The Bluetooth dialog on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_bluetooth/grant_bluetooth.dart';

final current = await grant.bluetooth.status();
final result = await grant.bluetooth.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.bluetooth.serviceStatus();
```

## Platform notes

- `serviceStatus()` tells whether Bluetooth is on, and `serviceStatusChanges` reports it now and whenever it changes. On iOS it is `unknown` until the permission is granted, since reading it would show the dialog.
- `requestServiceEnable()` shows the Android dialog that turns Bluetooth on and returns a `ServiceEnableResult`. On Android 12 and later it needs `BLUETOOTH_CONNECT`. Where the dialog is not available, the Bluetooth settings open, and the result is `settingsOpened` if Bluetooth is still off. After the user allows it, the call waits up to 5 seconds for the adapter to finish turning on and returns `enabled`. `openServiceSettings()` opens the Bluetooth settings. Both are Android only.
- Android 11 and earlier need no runtime permission for Bluetooth (scanning needs location there: use `grant_location`).
- On Android, declare only the permissions the app uses (`BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_ADVERTISE`); the request asks for those.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_bluetooth/grant_bluetooth.dart';

final fake = FakeGrant()..setStatus(grant.bluetooth, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
