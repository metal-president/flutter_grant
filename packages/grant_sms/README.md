# grant_sms

SMS and MMS permission for Flutter apps, on Android. On iOS and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** `request()` shows the system dialog when the system still can, and tells whether it was shown.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (JNI on Android).

> **Status:** 0.3.x. Breaking changes come with a new minor version (0.4.0).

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

final current = await grant.sms.status();
final result = await grant.sms.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

To explain the permission, ask for it and offer the settings in one call, use `ensure()`: see [grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call).

## Platform notes

- Declare the SMS permissions the app needs (`SEND_SMS`, `RECEIVE_SMS`, `READ_SMS`, `RECEIVE_WAP_PUSH`, `RECEIVE_MMS`); the request asks for those. Google Play restricts these permissions to some kinds of apps.
- Android 17 holds back SMS messages with one-time codes for three hours from apps that read SMS, both from the `SMS_RECEIVED` broadcast and from queries: WebOTP and SMS Retriever messages for every app, and other messages for apps that target Android 17 (API 37). The default SMS app and some others are exempt. To read a one-time code, use the SMS Retriever or SMS User Consent API of Google Play services, which need none of these permissions.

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
