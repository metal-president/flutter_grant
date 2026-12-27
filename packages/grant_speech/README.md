# grant_speech

Speech recognition permission for Flutter apps, on iOS. On Android and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.speech.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_speech
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSSpeechRecognitionUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_speech/grant_speech.dart';

final status = await grant.speech.ensure(
  explain: showExplanation, // Your "why the app needs speech recognition" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Recognize speech.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.speech.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| iOS 27.2 (Simulator) |
| --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/speech_ios.png" alt="The speech recognition dialog on iOS 27.2" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_speech/grant_speech.dart';

final current = await grant.speech.status();
final result = await grant.speech.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.speech.serviceStatus();
```

## Platform notes

- `serviceStatus()` tells whether speech recognition is available now (it can need a network connection). It returns `notAvailable` when there is no recognizer for the current language.
- On Android, speech recognition uses the microphone permission: see `grant_microphone`.

## Related packages

- [`grant_microphone`](https://pub.dev/packages/grant_microphone): recognizing live speech needs the microphone too; on Android, speech recognition needs only the microphone.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_speech/grant_speech.dart';

final fake = FakeGrant()..setStatus(grant.speech, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
