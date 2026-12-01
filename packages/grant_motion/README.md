# grant_motion

Motion and fitness (activity recognition) permission for Flutter apps, on iOS, Android and the web. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** `request()` shows the system dialog when the system still can, and tells whether it was shown.
- **Service status:** `serviceStatus()` tells whether the feature itself is on, separately from the permission.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.3.x. Breaking changes come with a new minor version (0.4.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_motion
   ```

2. iOS: add to `ios/Runner/Info.plist`. iOS ends an app that asks without the usage description.

   ```xml
   <key>NSMotionUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.ACTIVITY_RECOGNITION" />
   ```

4. Web: no setup. The page must be served over HTTPS (or from localhost); otherwise the status is `unsupported`.

To check the setup of an app, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) as a dev dependency and run `dart run grant_doctor`.

## Usage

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

- Activity recognition: walking, running, driving. `serviceStatus()` tells whether the device detects activity (iOS).
- Android 9 and earlier need no runtime permission: the status is `granted`.
- On the web this is the motion sensor permission of iOS Safari (`DeviceMotionEvent.requestPermission`), which is raw sensor data rather than activity recognition. Safari asks only when called from a user gesture, such as a tap; other browsers need no permission and report `granted`.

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
