# grant_media_library example

```dart
import 'package:grant_media_library/grant_media_library.dart';

final current = await grant.mediaLibrary.status();
final result = await grant.mediaLibrary.request();
if (result.status == PermissionStatus.denied &&
    result.dialog == PromptDialog.notShown) {
  // The system no longer asks: only the settings can change it.
  await grant.openAppSettings();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu of its other calls.
