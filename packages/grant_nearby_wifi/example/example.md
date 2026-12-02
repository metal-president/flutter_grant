# grant_nearby_wifi example

```dart
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';

final status = await grant.nearbyWifi.ensure(
  explain: showExplanation, // Your "why the app needs nearby Wi-Fi devices" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
if (status.isUsable) {
  // Find nearby Wi-Fi devices.
}
```

Or step by step:

```dart
final current = await grant.nearbyWifi.status();
final result = await grant.nearbyWifi.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.nearbyWifi.serviceStatus();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
