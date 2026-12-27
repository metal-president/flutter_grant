# grant_microphone

Microphone permission for Flutter apps, on iOS, Android and the web. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.microphone.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_microphone
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSMicrophoneUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.RECORD_AUDIO" />
   ```

4. Web: no setup. The page must be served over HTTPS (or from localhost); otherwise the status is `unsupported`.

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_microphone/grant_microphone.dart';

final status = await grant.microphone.ensure(
  explain: showExplanation, // Your "why the app needs the microphone" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use the microphone.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.microphone.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| iOS 27.2 (Simulator) | Android 17 (Emulator) |
| --- | --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/microphone_ios.png" alt="The microphone dialog on iOS 27.2" width="300"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/microphone_android.png" alt="The microphone dialog on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_microphone/grant_microphone.dart';

final current = await grant.microphone.status();
final result = await grant.microphone.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- The browser asks with a microphone stream that is stopped right away.

## Related packages

- [`grant_camera`](https://pub.dev/packages/grant_camera): recording video with sound needs the camera too.
- [`grant_speech`](https://pub.dev/packages/grant_speech): speech recognition, which iOS asks for separately from the microphone.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_microphone/grant_microphone.dart';

final fake = FakeGrant()..setStatus(grant.microphone, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
