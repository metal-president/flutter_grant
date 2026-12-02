# grant_microphone example

```dart
import 'package:grant_microphone/grant_microphone.dart';

final status = await grant.microphone.ensure(
  explain: showExplanation, // Your "why the app needs the microphone" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use the microphone.
}
```

Or step by step:

```dart
final current = await grant.microphone.status();
final result = await grant.microphone.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
