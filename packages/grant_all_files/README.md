# grant_all_files

All files access permission for Flutter apps, on Android. On iOS and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** the user allows this permission on a settings screen: `grant.allFiles.ensure()` opens it, waits until the user comes back and returns the status. Your own explanation before leaving the app fits in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_all_files
   ```

2. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE" />
   <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="29" />
   <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_all_files/grant_all_files.dart';

final status = await grant.allFiles.ensure(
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
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/allFiles_android.png" alt="The all files access settings screen on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_all_files/grant_all_files.dart';

final current = await grant.allFiles.status();
final status = await grant.allFiles.openSettings();
```

## Platform notes

- Android 11 and later: `openSettings()` opens the "All files access" screen of the app. On Android 10 and earlier it shows the storage permission dialog instead; on Android 10, apps that target it also need `android:requestLegacyExternalStorage="true"` on `<application>` for access beyond their own files.
- Google Play restricts `MANAGE_EXTERNAL_STORAGE` to apps whose core function needs it.

## Related packages

- [`grant_photos`](https://pub.dev/packages/grant_photos): photos and videos only, without all files access.
- [`grant_media_library`](https://pub.dev/packages/grant_media_library): audio files only, without all files access.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_all_files/grant_all_files.dart';

final fake = FakeGrant()..setStatus(grant.allFiles, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
