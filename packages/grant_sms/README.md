# grant_sms

SMS and MMS permission for Flutter apps, on Android. On iOS and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.sms.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_sms
   ```

2. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.SEND_SMS" />
   <uses-permission android:name="android.permission.READ_SMS" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_sms/grant_sms.dart';

final status = await grant.sms.ensure(
  explain: showExplanation, // Your "why the app needs SMS" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use SMS.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.sms.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| Android 17 (Emulator) |
| --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/sms_android.png" alt="The SMS dialog on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_sms/grant_sms.dart';

final current = await grant.sms.status();
final result = await grant.sms.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- Declare the SMS permissions the app needs (`SEND_SMS`, `RECEIVE_SMS`, `READ_SMS`, `RECEIVE_WAP_PUSH`, `RECEIVE_MMS`); the request asks for those. Google Play restricts these permissions to some kinds of apps.
- Android 17 holds back SMS messages with one-time codes for three hours from apps that read SMS, both from the `SMS_RECEIVED` broadcast and from queries: WebOTP and SMS Retriever messages for every app, and other messages for apps that target Android 17 (API 37). The default SMS app and some others are exempt. To read a one-time code, use the SMS Retriever or SMS User Consent API of Google Play services, which need none of these permissions.

## Related packages

- [`grant_contacts`](https://pub.dev/packages/grant_contacts): contacts, such as the names for phone numbers.
- [`grant_phone`](https://pub.dev/packages/grant_phone): calls and the call log.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_sms/grant_sms.dart';

final fake = FakeGrant()..setStatus(grant.sms, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
