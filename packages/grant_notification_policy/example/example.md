# grant_notification_policy example

```dart
import 'package:grant_notification_policy/grant_notification_policy.dart';

final status = await grant.notificationPolicy.ensure(
  explain: showSettingsExplanation, // Your "allow it on the next screen" dialog.
);
```

Or step by step:

```dart
final current = await grant.notificationPolicy.status();
final status = await grant.notificationPolicy.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
