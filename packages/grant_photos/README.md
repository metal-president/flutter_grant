# grant_photos

Photo library permission for Flutter apps, on iOS and Android. On the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.photos.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_photos
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSPhotoLibraryUsageDescription</key>
   <string>Explain why the app needs it.</string>
   <key>NSPhotoLibraryAddUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

3. Android: add to `android/app/src/main/AndroidManifest.xml`. This package declares no runtime permissions, so the app chooses which ones it asks for.

   ```xml
   <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
   <uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
   <uses-permission android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED" />
   <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
   <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="28" />
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_photos/grant_photos.dart';

final status = await grant.photos.ensure(
  explain: showExplanation, // Your "why the app needs photos" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the photos.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.photos.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| iOS 27.2 (Simulator) | Android 17 (Emulator) |
| --- | --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/photos_ios.png" alt="The photo library dialog on iOS 27.2" width="300"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/photos_android.png" alt="The photo library dialog on Android 17" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_photos/grant_photos.dart';

final current = await grant.photos.status();
final result = await grant.photos.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- Read and write access to the photo library. `limited` means the user chose some photos only (iOS 14 and later, Android 14 and later).
- While access is `limited`, `request()` shows nothing and returns `limited`. Call `presentLimitedPicker()` to let the user change which photos the app can see.
- To only save images, use `grant.photosAdd` instead of `grant.photos`: add-only access, without reading the library (`NSPhotoLibraryAddUsageDescription` on iOS; Android 10 and later need no permission, earlier versions `WRITE_EXTERNAL_STORAGE`). Declare only the keys and permissions of what the app uses.
- On Android 14 and later, declare `READ_MEDIA_VISUAL_USER_SELECTED` so that selected photos read as `limited` and stay allowed. Without it, the dialog still offers selected photos, but only for the current session: the status reads `granted`, and turns `denied` some time after the app goes to the background (a later request asks again).

## Related packages

- [`grant_camera`](https://pub.dev/packages/grant_camera): taking photos and videos.
- [`grant_media_library`](https://pub.dev/packages/grant_media_library): music and audio files, which Android 13 and later ask for separately.
- [`grant_all_files`](https://pub.dev/packages/grant_all_files): every file in shared storage, beyond photos and videos (Android; Google Play restricts it).

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_photos/grant_photos.dart';

final fake = FakeGrant()..setStatus(grant.photos, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
