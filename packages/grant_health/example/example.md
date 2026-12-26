# grant_health example

```dart
import 'package:grant_health/grant_health.dart';

final status = await grant.health
    .withIosTypes(read: {'HKQuantityTypeIdentifierHeartRate'})
    .ensure(
      explain: showExplanation, // Your "why the app needs health data" dialog.
      openSettings: offerSettings, // Your "open the settings?" dialog.
    );
if (status.isUsable) {
  // Read the health data.
}
```

Or step by step:

```dart
// iOS reads the status and asks for the types chosen here.
final health = grant.health.withIosTypes(
  read: {'HKQuantityTypeIdentifierHeartRate'},
);
final current = await health.status();
final result = await health.request();
if (result.needsSettings) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await health.serviceStatus();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
