# grant_location_gms example

```dart
import 'package:grant_location_gms/grant_location_gms.dart';

if (await grant.location.serviceStatus() == ServiceStatus.disabled) {
  final result = await grant.location.requestServiceEnable();
}
```

The [example app](https://github.com/metal-president/flutter_grant/tree/main/example)
in the repository lists every permission with its status, a button to ask
for it and a menu of its other calls.
