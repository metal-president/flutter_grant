# grant_battery_optimization example

```dart
import 'package:grant_battery_optimization/grant_battery_optimization.dart';

final status = await grant.batteryOptimization.ensure(
  explain: showSettingsExplanation, // Your "allow it on the next screen" dialog.
);
```

Or step by step:

```dart
final current = await grant.batteryOptimization.status();
final status = await grant.batteryOptimization.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
