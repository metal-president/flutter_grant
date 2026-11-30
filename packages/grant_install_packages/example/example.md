# grant_install_packages example

```dart
import 'package:grant_install_packages/grant_install_packages.dart';

final current = await grant.installPackages.status();
final status = await grant.installPackages.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu of its other calls.
