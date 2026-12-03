# grant_exact_alarm

Exact alarms permission for Flutter apps, on Android. On iOS and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** the user allows this permission on a settings screen: `grant.exactAlarm.ensure()` opens it, waits until the user comes back and returns the status. Your own explanation before leaving the app fits in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_exact_alarm
   ```

2. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_exact_alarm/grant_exact_alarm.dart';

final status = await grant.exactAlarm.ensure(
  explain: showSettingsExplanation, // Your "allow it on the next screen" dialog.
);
```

`showSettingsExplanation` stands for the app's own dialog: it returns a
`Future<bool>`, whether to go on. This one call returns at once when the
permission is already allowed. Otherwise it shows your explanation, opens
the settings screen and returns the status once the user is back. Leave out
`explain` to open the screen right away. See
[grant](https://pub.dev/packages/grant#settings-only-permissions) for more.

| Android 17 (Emulator) |
| --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/exactAlarm_android.png" alt="The exact alarms settings screen on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_exact_alarm/grant_exact_alarm.dart';

final current = await grant.exactAlarm.status();
final status = await grant.exactAlarm.openSettings();
```

## Platform notes

- Android 12 and later: `openSettings()` opens the "Alarms & reminders" screen of the app. Earlier versions report `granted`.
- From Android 13, apps whose core function is an alarm clock or calendar can declare `USE_EXACT_ALARM` instead, which is granted at install (Google Play reviews it). Keep `SCHEDULE_EXACT_ALARM` with `android:maxSdkVersion="32"` for Android 12.

## Related packages

- [`grant_notifications`](https://pub.dev/packages/grant_notifications): showing a notification when the alarm goes off, which needs the notification permission on Android 13 and later.
- [`grant_full_screen_intent`](https://pub.dev/packages/grant_full_screen_intent): showing the alarm full screen on the lock screen.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_exact_alarm/grant_exact_alarm.dart';

final fake = FakeGrant()..setStatus(grant.exactAlarm, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
