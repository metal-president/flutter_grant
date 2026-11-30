# grant_bluetooth example

```dart
import 'package:grant_bluetooth/grant_bluetooth.dart';

final current = await grant.bluetooth.status();
final result = await grant.bluetooth.request();
if (result.status == PermissionStatus.denied &&
    result.dialog == PromptDialog.notShown) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
final service = await grant.bluetooth.serviceStatus();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu of its other calls.
