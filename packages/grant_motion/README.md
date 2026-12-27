# grant_motion

Motion and fitness (activity recognition) permission for Flutter apps, on iOS, Android and the web. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.motion.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_motion
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSMotionUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.ACTIVITY_RECOGNITION" />
   ```

4. Web: no setup. The page must be served over HTTPS (or from localhost); otherwise the status is `unsupported`.

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_motion/grant_motion.dart';

final status = await grant.motion.ensure(
  explain: showExplanation, // Your "why the app needs motion data" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the motion data.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.motion.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| Android 17 (Emulator) |
| --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/motion_android.png" alt="The activity recognition dialog on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_motion/grant_motion.dart';

final current = await grant.motion.status();
final result = await grant.motion.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.motion.serviceStatus();
```

## Platform notes

- Activity recognition: walking, running, driving. On iOS, `serviceStatus()` tells whether the device can detect activity; on Android and the web it returns `unsupported`.
- Android 9 and earlier need no runtime permission: the status is `granted`.
- On the web this is the motion sensor permission of iOS Safari (`DeviceMotionEvent.requestPermission`), which is raw sensor data rather than activity recognition. Safari asks only when called from a user gesture, such as a tap; other browsers need no permission and report `granted`. Browsers have no common Permissions API name for it, so on the web `statusChanges` reads the status again only when the page comes back to the foreground.

## Related packages

- [`grant_health`](https://pub.dev/packages/grant_health): steps and workouts stored in HealthKit or Health Connect.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_motion/grant_motion.dart';

final fake = FakeGrant()..setStatus(grant.motion, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
