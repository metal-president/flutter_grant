# grant_battery_optimization

Exemption from battery optimization permission for Flutter apps, on Android. On iOS and the web the status is `unsupported`. Part of the
[grant](https://pub.dev/packages/grant) packages: one package per
permission, with the shared types re-exported from `grant`.

- **One call to ask:** the user allows this permission on a settings screen: `openSettings()` opens it, waits until the user comes back and returns the status.
- **Testable:** `package:grant/testing.dart` replaces the permission with a fake in app tests.
- **Lightweight:** links only this permission's APIs; no platform channels (FFI on iOS, JNI on Android).

> **Status:** in development, not published yet. The first release will be
> 0.1.0.

## Getting started

1. Add the package:

   ```bash
   flutter pub add grant_battery_optimization
   ```

2. Android: no setup.

## Usage

```dart
import 'package:grant_battery_optimization/grant_battery_optimization.dart';

final current = await grant.batteryOptimization.status();
final status = await grant.batteryOptimization.openSettings();
```

## Platform notes

- `openSettings()` opens the battery optimization list, where the user finds the app; no manifest entry is needed.
- `requestDirect()` shows a dialog that exempts the app in one tap. It needs `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` in the manifest, which this package does not add: Google Play allows it only for apps whose core function needs it.

## Testing

Install a fake in app tests to reproduce any state without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_battery_optimization/grant_battery_optimization.dart';

final fake = FakeGrant()..setStatus(grant.batteryOptimization, PermissionStatus.denied);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
