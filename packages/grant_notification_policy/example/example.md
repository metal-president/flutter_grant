# grant_notification_policy example

```dart
import 'package:grant_notification_policy/grant_notification_policy.dart';

final current = await grant.notificationPolicy.status();
final status = await grant.notificationPolicy.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu of its other calls.
