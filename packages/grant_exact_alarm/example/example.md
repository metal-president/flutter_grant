# grant_exact_alarm example

```dart
import 'package:grant_exact_alarm/grant_exact_alarm.dart';

final current = await grant.exactAlarm.status();
final status = await grant.exactAlarm.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu of its other calls.
