# grant_reminders example

```dart
import 'package:grant_reminders/grant_reminders.dart';

final status = await grant.reminders.ensure(
  explain: showExplanation, // Your "why the app needs reminders" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the reminders.
}
```

Or step by step:

```dart
final current = await grant.reminders.status();
final result = await grant.reminders.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
