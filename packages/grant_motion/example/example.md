# grant_motion example

```dart
import 'package:grant_motion/grant_motion.dart';

final status = await grant.motion.ensure(
  explain: showExplanation, // Your "why the app needs motion data" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the motion data.
}
```

Or step by step:

```dart
final current = await grant.motion.status();
final result = await grant.motion.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.motion.serviceStatus();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
