# grant_siri

Siri permission for Flutter apps, on iOS. On Android and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.siri.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_siri
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSSiriUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. iOS: add the Siri capability to the Runner target in Xcode (Signing & Capabilities).

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_siri/grant_siri.dart';

final status = await grant.siri.ensure(
  explain: showExplanation, // Your "why the app needs Siri" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use Siri.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.siri.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

For more control, use the steps on their own:

```dart
import 'package:grant_siri/grant_siri.dart';

final current = await grant.siri.status();
final result = await grant.siri.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- Without the Siri capability, `status()` and `request()` throw `GrantConfigurationException`: the package checks the app's entitlements first, because SiriKit would end the app.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_siri/grant_siri.dart';

final fake = FakeGrant()..setStatus(grant.siri, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
