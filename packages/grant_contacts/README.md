# grant_contacts

Contacts permission for Flutter apps, on iOS and Android. On the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.contacts.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_contacts
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSContactsUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.READ_CONTACTS" />
   <uses-permission android:name="android.permission.WRITE_CONTACTS" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_contacts/grant_contacts.dart';

final status = await grant.contacts.ensure(
  explain: showExplanation, // Your "why the app needs contacts" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the contacts.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.contacts.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| iOS 27.2 (Simulator) | Android 17 (Emulator) |
| --- | --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/contacts_ios.png" alt="The contacts dialog on iOS 27.2" width="300"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/contacts_android.png" alt="The contacts dialog on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_contacts/grant_contacts.dart';

final current = await grant.contacts.status();
final result = await grant.contacts.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- `limited` means the user chose some contacts only (iOS 18 and later). To add more, send the user to the settings with `grant.openAppSettings()`: the iOS picker for more contacts exists only in SwiftUI.
- On Android, declare only the permissions the app uses; the request asks for those.
- Android 17 and later have a system contact picker, which gives the app only the contacts the user picks, with no permission. For apps that target Android 17 (API 37), Google Play allows `READ_CONTACTS` only when the picker is not enough. Google Play also notes that for apps that target API 38, `WRITE_CONTACTS` no longer adds, changes or deletes contacts; open the system's screens for that instead (`Intent.ACTION_INSERT`, `Intent.ACTION_EDIT`).

## Related packages

- [`grant_phone`](https://pub.dev/packages/grant_phone): calls and the call log (Android).
- [`grant_sms`](https://pub.dev/packages/grant_sms): SMS and MMS (Android).

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_contacts/grant_contacts.dart';

final fake = FakeGrant()..setStatus(grant.contacts, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
