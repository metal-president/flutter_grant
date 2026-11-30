# grant example

```dart
import 'package:grant_camera/grant_camera.dart';

final status = await grant.camera.status();
if (status != PermissionStatus.granted) {
  final result = await grant.camera.request();
  if (result.status == PermissionStatus.denied &&
      result.dialog == PromptDialog.notShown) {
    // The system no longer asks: only the settings can change it.
    await grant.openAppSettings();
  }
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu of its other calls.
