# grant_app_tracking

App tracking (App Tracking Transparency) permission for Flutter apps, on iOS. On Android and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One line to ask:** `grant.appTracking.ensure()` checks the status, asks with the system dialog when needed and returns the result. Your own explanation and settings prompt fit in the same call.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS).

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_app_tracking
   ```

2. iOS: add to `ios/Runner/Info.plist`. Without the usage description, the call throws `GrantConfigurationException` instead of letting iOS end the app.

   ```xml
   <key>NSUserTrackingUsageDescription</key>
   <string>Explain why the app needs it.</string>
   ```

To check the setup, add [`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:

```bash
flutter pub add dev:grant_doctor
dart run grant_doctor
```

## Usage

```dart
import 'package:grant_app_tracking/grant_app_tracking.dart';

final status = await grant.appTracking.ensure(
  explain: showExplanation, // Your "why the app needs tracking" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Tracking is allowed.
}
```

`showExplanation` and `offerSettings` stand for the app's own dialogs. The
first gets an `ExplainReason` (why to explain), the second a `bool` (whether
the app can open the settings). Both return a `Future<bool>`, whether to go
on.

This one call reads the status, shows your explanation, asks with the system
dialog and, when only the settings can change it, offers to open them and
reads the status again once the user is back. Leave out a callback to skip
that step, or both for a plain `grant.appTracking.ensure()`. See
[grant](https://pub.dev/packages/grant#explaining-asking-and-the-settings-in-one-call)
for each step.

| iOS 27.2 (Simulator) |
| --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/appTracking_ios.png" alt="The tracking dialog on iOS 27.2" width="300"> |

For more control, use the steps on their own:

```dart
import 'package:grant_app_tracking/grant_app_tracking.dart';

final current = await grant.appTracking.status();
final result = await grant.appTracking.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

## Platform notes

- iOS shows the dialog only while the app is active. Ask once the first screen is visible.
- In the EU, iOS 27.2 and later can show the prompt as a full-page sheet; in France, Germany, Italy, Poland and Romania it is always one. Its text comes from the optional `NSUserTrackingMarkdownUsageDescription`, which takes Markdown (bold, italic, bullet lists and paragraphs), and otherwise from `NSUserTrackingUsageDescription`. Outside the EU, iOS uses `NSUserTrackingUsageDescription` only.

  ```xml
  <key>NSUserTrackingMarkdownUsageDescription</key>
  <string>Explain **why** the app needs it.</string>
  ```
- `request()` takes the options of that prompt (iOS 27.2 and later): `preferExpandedInterface` shows the sheet in the rest of the EU too, and `additionalInformation` adds an Additional Information button. A tap on it closes the sheet without an answer and returns `notDetermined` with `dialog: shown`: show the app's own explanation, then ask again.

  ```dart
  final result = await grant.appTracking.request(
    preferExpandedInterface: true,
    additionalInformation: true,
  );
  if (result.status == PermissionStatus.notDetermined &&
      result.dialog == PromptDialog.shown) {
    // Additional Information: explain, then call request() again.
  }
  ```
- In the EU, once the user answers, iOS does not show the prompt again for a year. With either option, iOS 27.2 and later are asked even when the status is `denied`; if it stays denied, the dialog is `unknown`, since iOS does not tell whether it showed the prompt.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_app_tracking/grant_app_tracking.dart';

final fake = FakeGrant()..setStatus(grant.appTracking, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
