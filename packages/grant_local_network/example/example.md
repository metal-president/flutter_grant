# grant_local_network example

```dart
import 'package:grant_local_network/grant_local_network.dart';

final status = await grant.localNetwork.ensure(
  explain: showExplanation, // Your "why the app needs the local network" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Use the local network.
}
```

Or step by step:

```dart
final current = await grant.localNetwork.status();
final result = await grant.localNetwork.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
