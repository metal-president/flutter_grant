# grant_install_packages example

```dart
import 'package:grant_install_packages/grant_install_packages.dart';

final status = await grant.installPackages.ensure(
  explain: showSettingsExplanation, // Your "allow it on the next screen" dialog.
);
```

Or step by step:

```dart
final current = await grant.installPackages.status();
final status = await grant.installPackages.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
