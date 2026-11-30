# grant_overlay example

```dart
import 'package:grant_overlay/grant_overlay.dart';

final current = await grant.overlay.status();
final status = await grant.overlay.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu of its other calls.
