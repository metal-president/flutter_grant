# grant_photos example

```dart
import 'package:grant_photos/grant_photos.dart';

final status = await grant.photos.ensure(
  explain: showExplanation, // Your "why the app needs photos" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Read the photos.
}
```

Or step by step:

```dart
final current = await grant.photos.status();
final result = await grant.photos.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
