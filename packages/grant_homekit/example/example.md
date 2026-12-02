# grant_homekit example

```dart
import 'package:grant_homekit/grant_homekit.dart';

final status = await grant.homeKit.ensure(
  explain: showExplanation, // Your "why the app needs HomeKit" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use HomeKit.
}
```

Or step by step:

```dart
final current = await grant.homeKit.status();
final result = await grant.homeKit.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
