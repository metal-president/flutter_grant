# grant_camera example

```dart
import 'package:grant_camera/grant_camera.dart';

final status = await grant.camera.ensure(
  explain: showExplanation, // Your "why the app needs the camera" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use the camera.
}
```

Or step by step:

```dart
final current = await grant.camera.status();
final result = await grant.camera.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
