# grant_exact_alarm

Exact alarms permission for Flutter apps, on Android. On iOS and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** the user allows this permission on a settings screen: `openSettings()` opens it, waits until the user comes back and returns the status.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (JNI on Android).

> **Status:** 0.3.x. Breaking changes come with a new minor version (0.4.0).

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

final current = await grant.exactAlarm.status();
final status = await grant.exactAlarm.openSettings();
```

## Platform notes

- Android 12 and later: `openSettings()` opens the "Alarms & reminders" screen of the app. Earlier versions report `granted`.
- From Android 13, apps whose core function is an alarm clock or calendar can declare `USE_EXACT_ALARM` instead, which is granted at install (Google Play reviews it). Keep `SCHEDULE_EXACT_ALARM` with `android:maxSdkVersion="32"` for Android 12.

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
