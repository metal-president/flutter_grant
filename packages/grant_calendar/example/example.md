# grant_calendar example

```dart
import 'package:grant_calendar/grant_calendar.dart';

final status = await grant.calendar.ensure(
  explain: showExplanation, // Your "why the app needs the calendar" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the calendar.
}
```

Or step by step:

```dart
final current = await grant.calendar.status();
final result = await grant.calendar.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
