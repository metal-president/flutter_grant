# grant_speech example

```dart
import 'package:grant_speech/grant_speech.dart';

final status = await grant.speech.ensure(
  explain: showExplanation, // Your "why the app needs speech recognition" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Recognize speech.
}
```

Or step by step:

```dart
final current = await grant.speech.status();
final result = await grant.speech.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.speech.serviceStatus();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
