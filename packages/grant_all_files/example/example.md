# grant_all_files example

```dart
import 'package:grant_all_files/grant_all_files.dart';

final status = await grant.allFiles.ensure(
  explain: showSettingsExplanation, // Your "allow it on the next screen" dialog.
);
```

Or step by step:

```dart
final current = await grant.allFiles.status();
final status = await grant.allFiles.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
