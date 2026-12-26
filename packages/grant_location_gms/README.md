# grant_location_gms

Android only: asks the user to turn on location services with the Google
Play services dialog, as `grant.location.requestServiceEnable()`. An add-on for
[`grant_location`](https://pub.dev/packages/grant_location), kept in its own
package so that apps without Google Play services (for example on F-Droid)
do not depend on it.

- **One call:** shows the dialog that turns location on, and tells whether it
  is on afterwards, and if not, why.
- **Without Google Play services:** opens the location settings if location
  is off, and reports the state once the user is back.
- **Testable:** `package:grant/testing.dart` fakes the result in app tests.

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Getting started

1. Add the package (it brings `grant_location`):

   ```bash
   flutter pub add grant_location_gms
   ```

2. Set up `grant_location` as its
   [README](https://pub.dev/packages/grant_location) says.

The package adds the Google Play services location library
(`com.google.android.gms:play-services-location`) to the Android app.

## Usage

```dart
import 'package:grant_location_gms/grant_location_gms.dart';

if (await grant.location.serviceStatus() == ServiceStatus.disabled) {
  switch (await grant.location.requestServiceEnable()) {
    case ServiceEnableResult.enabled:
      break; // Location is on.
    case ServiceEnableResult.declined:
      break; // The user left it off.
    case ServiceEnableResult.settingsOpened:
      break; // No Google Play services: the settings opened, still off.
    case ServiceEnableResult.notAvailable:
      break; // The device cannot turn location on: don't ask again.
    case ServiceEnableResult.notShown:
      break; // Nothing could be shown (no activity): ask again later.
    case ServiceEnableResult.unsupported:
      break; // iOS or the web: explain the setting to the user.
  }
}
```

## Platform notes

- By default the dialog appears only while location is off, and `enabled`
  means `grant.location.serviceStatus()` is now `enabled`.
  `requestServiceEnable(highAccuracy: true)` also asks for the "Google
  Location Accuracy" improvement; then the dialog can appear while location
  is on, and the result is `enabled` even if the user declines it.
- Apps that use `grant_location_always` call the same
  `grant.location.requestServiceEnable()`: location services are one switch
  for both permissions.
- `settingsOpened` means that Google Play services could not be used
  (missing, disabled or updating), so the location settings opened instead.
  When the device cannot turn location on and Google Play services are
  unavailable too, the result is `notAvailable`.
- iOS and the web return `unsupported`: apps cannot ask to turn location on
  or open its settings there, so explain the setting to the user.
- The call always completes: if the activity goes away or the engine is
  detached while the dialog is open, it returns `notShown` (or `enabled` if
  location is on). A call while another is in progress waits for it and
  returns the same result. Only an unexpected failure of Google Play
  services throws a `GrantException`.

## Related packages

- [`grant_location`](https://pub.dev/packages/grant_location): location while the app is in use; this add-on adds `requestServiceEnable()` to it.
- [`grant_location_always`](https://pub.dev/packages/grant_location_always): location while the app is in the background, which uses the same location services.

## Testing

Install a fake in app tests to reproduce any result without the OS. The
fakes are in `grant`, so add it as a dev dependency:

```bash
flutter pub add dev:grant
```

```dart
import 'package:grant/testing.dart';
import 'package:grant_location_gms/grant_location_gms.dart';

final fake = FakeGrant()
  ..onRequestServiceEnable(grant.location, ServiceEnableResult.enabled);
GrantTesting.install(fake);
// ... run the code under test, then:
GrantTesting.reset();
```

See [grant](https://pub.dev/packages/grant#testing) for more.

## License

MIT
