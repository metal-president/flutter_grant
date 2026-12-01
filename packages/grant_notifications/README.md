# grant_notifications

Notifications permission for Flutter apps, on iOS, Android and the web. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** `request()` shows the system dialog when the system still can, and tells whether it was shown.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.3.x. Breaking changes come with a new minor version (0.4.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_notifications
   ```

2. iOS: no setup.

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
   ```

4. Web: no setup. The page must be served over HTTPS (or from localhost); otherwise the status is `unsupported`.

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_notifications/grant_notifications.dart';

final current = await grant.notifications.status();
final result = await grant.notifications.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

To explain the permission, ask for it and offer the settings in one call, use `ensure()`: see [grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call).

## Platform notes

- `request(provisional: true)` asks for provisional authorization on iOS: no dialog, notifications go quietly to Notification Center, and the status is `provisional` (`isUsable` is true). A later `request()` shows the normal dialog.
- `openSettings()` opens the app's notification settings (iOS 16 and later and Android; the app's page on earlier iOS) and returns the status once the user is back.
- Android 13 and later (for apps that target 13 or later) show a dialog. Earlier versions have no runtime permission: the status follows the app's notification setting and a request shows nothing.
- The browser asks with `Notification.requestPermission`.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_notifications/grant_notifications.dart';

final fake = FakeGrant()..setStatus(grant.notifications, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
