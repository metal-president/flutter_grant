# grant_siri example

```dart
import 'package:grant_siri/grant_siri.dart';

final status = await grant.siri.ensure(
  explain: showExplanation, // Your "why the app needs Siri" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use Siri.
}
```

Or step by step:

```dart
final current = await grant.siri.status();
final result = await grant.siri.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
