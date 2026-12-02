# grant_app_tracking example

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

Or step by step:

```dart
final current = await grant.appTracking.status();
final result = await grant.appTracking.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
