# grant_location example

```dart
import 'package:grant_location/grant_location.dart';

final status = await grant.location.ensure(
  explain: showExplanation, // Your "why the app needs location" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the location.
}
```

Or step by step:

```dart
final current = await grant.location.status();
final result = await grant.location.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.location.serviceStatus();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
