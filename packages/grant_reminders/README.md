# grant_reminders

Reminders permission for Flutter apps, on iOS. On Android and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** `request()` shows the system dialog when the system still can, and tells whether it was shown.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS).

> **Status:** 0.3.x. Breaking changes come with a new minor version (0.4.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_reminders
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSRemindersFullAccessUsageDescription</key>
   <string>Explain why the app needs it.</string>
   <key>NSRemindersUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_reminders/grant_reminders.dart';

final current = await grant.reminders.status();
final result = await grant.reminders.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

To explain the permission, ask for it and offer the settings in one call, use `ensure()`: see [grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call).

## Platform notes

- `NSRemindersFullAccessUsageDescription` is for iOS 17 and later, `NSRemindersUsageDescription` for iOS 16 and earlier.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_reminders/grant_reminders.dart';

final fake = FakeGrant()..setStatus(grant.reminders, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
