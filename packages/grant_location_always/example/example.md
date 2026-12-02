# grant_location_always example

```dart
import 'package:grant_location_always/grant_location_always.dart';

final status = await grant.locationAlways.ensure(
  explain: showExplanation, // Your "why the app needs location at all times" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the location in the background.
}
```

Or step by step:

```dart
final current = await grant.locationAlways.status();
final result = await grant.locationAlways.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.locationAlways.serviceStatus();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
