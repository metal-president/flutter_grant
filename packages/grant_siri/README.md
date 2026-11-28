# grant_siri

Siri permission for Flutter apps, on iOS. On Android and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** `request()` shows the system dialog when the system still can, and tells whether it was shown.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** in development, not published yet. The first release will be
> 0.1.0.

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_siri
   ```

2. iOS: add to `ios/Runner/Info.plist`. iOS ends an app that asks without the usage description.

   ```xml
   <key>NSSiriUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

## Usage

```dart
import 'package:grant_siri/grant_siri.dart';

final current = await grant.siri.status();
final result = await grant.siri.request();
if (result.status == PermissionStatus.denied &&
    result.dialog == PromptDialog.notShown) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- The app needs the Siri capability. SiriKit ends any app that calls it without one, so this package first checks the app's entitlements and throws `GrantConfigurationException` instead.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_siri/grant_siri.dart';

final fake = FakeGrant()..setStatus(grant.siri, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
