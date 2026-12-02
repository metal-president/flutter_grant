# grant_notifications example

```dart
import 'package:grant_notifications/grant_notifications.dart';

final status = await grant.notifications.ensure(
  explain: showExplanation, // Your "why the app needs notifications" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Send notifications.
}
```

Or step by step:

```dart
final current = await grant.notifications.status();
final result = await grant.notifications.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.notifications.openSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
