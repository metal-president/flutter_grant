# grant_notifications

Notifications permission for Flutter apps, on iOS, Android and the web. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.notifications.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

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

final status = await grant.notifications.ensure(
  explain: showExplanation, // Your "why the app needs notifications" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Send notifications.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.notifications.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| iOS 27.2 (Simulator) | Android 17 (Emulator) |
| --- | --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/notifications_ios.png" alt="The notifications dialog on iOS 27.2" width="300"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/notifications_android.png" alt="The notifications dialog on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_notifications/grant_notifications.dart';

final current = await grant.notifications.status();
final result = await grant.notifications.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- `request(provisional: true)` asks for provisional authorization on iOS: no dialog, notifications go quietly to Notification Center, and the status is `provisional` (`isUsable` is true). A later `request()` shows the normal dialog.
- `openSettings()` opens the app's notification settings (iOS 16 and later and Android; the app's page on earlier iOS) and returns the status once the user is back.
- Android 13 and later (for apps that target 13 or later) show a dialog. Earlier versions have no runtime permission: the status follows the app's notification setting and a request shows nothing.
- The browser asks with `Notification.requestPermission`.

## Related packages

- [`grant_exact_alarm`](https://pub.dev/packages/grant_exact_alarm): notifications at an exact time, such as reminders (Android).
- [`grant_full_screen_intent`](https://pub.dev/packages/grant_full_screen_intent): full-screen notifications for calls and alarms (Android).
- [`grant_notification_policy`](https://pub.dev/packages/grant_notification_policy): changing Do Not Disturb (Android).
- [`grant_focus_status`](https://pub.dev/packages/grant_focus_status): whether a Focus is on, for communication apps (iOS).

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
