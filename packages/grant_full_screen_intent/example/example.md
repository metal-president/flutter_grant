# grant_full_screen_intent example

```dart
import 'package:grant_full_screen_intent/grant_full_screen_intent.dart';

final status = await grant.fullScreenIntent.ensure(
  explain: showSettingsExplanation, // Your "allow it on the next screen" dialog.
);
```

Or step by step:

```dart
final current = await grant.fullScreenIntent.status();
final status = await grant.fullScreenIntent.openSettings();
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu with `ensure()` and its other calls.
