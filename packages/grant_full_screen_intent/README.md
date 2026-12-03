# grant_full_screen_intent

Full-screen notifications (full-screen intents) permission for Flutter apps, on Android. On iOS and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** the user allows this permission on a settings screen: `grant.fullScreenIntent.ensure()` opens it, waits until the user comes back and returns the status. Your own explanation before leaving the app fits in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_full_screen_intent
   ```

2. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_full_screen_intent/grant_full_screen_intent.dart';

final status = await grant.fullScreenIntent.ensure(
  explain: showSettingsExplanation, // Your "allow it on the next screen" dialog.
);
```

`showSettingsExplanation` stands for the app's own dialog: it returns a
`Future<bool>`, whether to go on. This one call returns at once when the
permission is already allowed. Otherwise it shows your explanation, opens
the settings screen and returns the status once the user is back. Leave out
`explain` to open the screen right away. See
[grant](https://pub.dev/packages/grant#settings-only-permissions) for more.

For more control, use the steps on their own:

```dart
import 'package:grant_full_screen_intent/grant_full_screen_intent.dart';

final current = await grant.fullScreenIntent.status();
final status = await grant.fullScreenIntent.openSettings();
```

## Platform notes

- Android 14 and later: `openSettings()` opens the full-screen notification screen of the app. Earlier versions report `granted`. Google Play grants this permission at install only to calling and alarm apps.

## Related packages

- [`grant_notifications`](https://pub.dev/packages/grant_notifications): full-screen intents are notifications, so Android 13 and later need the notification permission too.
- [`grant_exact_alarm`](https://pub.dev/packages/grant_exact_alarm): starting an alarm at an exact time.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_full_screen_intent/grant_full_screen_intent.dart';

final fake = FakeGrant()..setStatus(grant.fullScreenIntent, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
