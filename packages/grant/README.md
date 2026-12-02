# grant

Runtime permissions for Flutter apps, one package per permission, with one
Dart API on iOS, Android and the web. This package holds the shared types;
apps depend on the permission packages they use, such as
[`grant_camera`](https://pub.dev/packages/grant_camera), which re-export it.

- **One package per permission:** an app links only the permission APIs of
  the packages it uses, so it never carries code (or App Store review
  questions) for permissions it does not ask for.
- **One API:** `grant.camera.status()`, `grant.camera.request()`,
  `grant.overlay.openSettings()`, `grant.location.serviceStatus()` and
  `grant.openAppSettings()`, on every platform.
- **Tells whether a dialog was shown:** a request result says whether the
  system showed its dialog, so an app knows when only the settings can
  change a permission (Android's "Don't ask again" included).
- **One call to explain, ask and send to the settings:** `ensure()` runs
  the whole flow with the app's own explanation and settings prompts.
- **Setup check:** [`grant_doctor`](https://pub.dev/packages/grant_doctor)
  tells an app which Info.plist keys, manifest entries and Xcode
  capabilities it lacks, before it runs.
- **Settings-only permissions:** permissions that the user allows on a
  settings screen (battery optimization, all files access, exact alarms,
  drawing over other apps, ...) open that screen and report the status once
  the user is back.
- **Service status:** whether location services, Bluetooth or Wi-Fi are on,
  separately from the permission.
- **iOS provisional notifications:** request and report them.
- **Testable:** `package:grant/testing.dart` replaces every permission with
  a fake, so app tests reproduce any state without the OS.
- **Lightweight:** no platform channels (native code is called through
  [FFIgen](https://pub.dev/packages/ffigen) and
  [JNIgen](https://pub.dev/packages/jnigen)), and runtime dependencies are
  only Dart and Flutter team packages (`ffi`, `objective_c`, `jni`, `web`,
  `meta`). The one exception is the optional `grant_location_gms`, which
  adds Google Play services.

> **Status:** 0.3.x. Breaking changes come with a new minor version (0.4.0).

## Contents

- [Platform support](#platform-support)
- [Getting started](#getting-started)
- [Usage](#usage)
  - [Check and request](#check-and-request)
  - [Explaining, asking and the settings in one call](#explaining-asking-and-the-settings-in-one-call)
  - [Statuses](#statuses)
  - [Settings-only permissions](#settings-only-permissions)
  - [Service status](#service-status)
  - [Opening the app's settings](#opening-the-apps-settings)
  - [Watching for changes](#watching-for-changes)
  - [Explaining before asking (Android)](#explaining-before-asking-android)
  - [Setup errors](#setup-errors)
- [Testing](#testing)
- [Platform limits](#platform-limits)
- [How it works](#how-it-works)

## Platform support

**Requirements:** Flutter 3.50+, iOS 15.0+, Android 7.0 (API 24)+. On the
web, pages must be served over HTTPS (or from localhost).

| Package | iOS | Android | Web |
| --- | --- | --- | --- |
| [`grant_camera`](https://pub.dev/packages/grant_camera) | ✓ | ✓ | ✓ |
| [`grant_microphone`](https://pub.dev/packages/grant_microphone) | ✓ | ✓ | ✓ |
| [`grant_photos`](https://pub.dev/packages/grant_photos) (also add-only: `grant.photosAdd`) | ✓ | ✓ | |
| [`grant_location`](https://pub.dev/packages/grant_location) | ✓ | ✓ | ✓ |
| [`grant_location_always`](https://pub.dev/packages/grant_location_always) | ✓ | ✓ | |
| [`grant_location_gms`](https://pub.dev/packages/grant_location_gms) (add-on) | | ✓ | |
| [`grant_motion`](https://pub.dev/packages/grant_motion) | ✓ | ✓ | ✓ |
| [`grant_contacts`](https://pub.dev/packages/grant_contacts) | ✓ | ✓ | |
| [`grant_calendar`](https://pub.dev/packages/grant_calendar) (also write-only: `grant.calendarWrite`) | ✓ | ✓ | |
| [`grant_notifications`](https://pub.dev/packages/grant_notifications) | ✓ | ✓ | ✓ |
| [`grant_bluetooth`](https://pub.dev/packages/grant_bluetooth) | ✓ | ✓ | |
| [`grant_media_library`](https://pub.dev/packages/grant_media_library) | ✓ | ✓ | |
| [`grant_health`](https://pub.dev/packages/grant_health) | ✓ | ✓ | |
| [`grant_local_network`](https://pub.dev/packages/grant_local_network) | ✓ | ✓ | |
| [`grant_reminders`](https://pub.dev/packages/grant_reminders) | ✓ | | |
| [`grant_speech`](https://pub.dev/packages/grant_speech) | ✓ | | |
| [`grant_app_tracking`](https://pub.dev/packages/grant_app_tracking) | ✓ | | |
| [`grant_siri`](https://pub.dev/packages/grant_siri) | ✓ | | |
| [`grant_focus_status`](https://pub.dev/packages/grant_focus_status) | ✓ | | |
| [`grant_homekit`](https://pub.dev/packages/grant_homekit) | ✓ | | |
| [`grant_phone`](https://pub.dev/packages/grant_phone) | | ✓ | |
| [`grant_sms`](https://pub.dev/packages/grant_sms) | | ✓ | |
| [`grant_nearby_wifi`](https://pub.dev/packages/grant_nearby_wifi) | | ✓ | |
| [`grant_exact_alarm`](https://pub.dev/packages/grant_exact_alarm) | | ✓ | |
| [`grant_overlay`](https://pub.dev/packages/grant_overlay) | | ✓ | |
| [`grant_install_packages`](https://pub.dev/packages/grant_install_packages) | | ✓ | |
| [`grant_battery_optimization`](https://pub.dev/packages/grant_battery_optimization) | | ✓ | |
| [`grant_all_files`](https://pub.dev/packages/grant_all_files) | | ✓ | |
| [`grant_notification_policy`](https://pub.dev/packages/grant_notification_policy) | | ✓ | |
| [`grant_full_screen_intent`](https://pub.dev/packages/grant_full_screen_intent) | | ✓ | |

Where a package has no ✓, its permission reports `unsupported`, and the app
still builds.

## Getting started

1. Add the packages of the permissions your app uses:

   ```bash
   flutter pub add grant_camera grant_location
   ```

2. Do the setup each package lists in its README:

   - **iOS:** add the usage description to `ios/Runner/Info.plist`, such as
     `NSCameraUsageDescription`. Without it, the call throws
     `GrantConfigurationException` instead of letting iOS end the app.
   - **Android:** add the permissions to
     `android/app/src/main/AndroidManifest.xml`. The packages declare no
     runtime permissions, so the app chooses which ones it asks for.

3. Check the setup with [`grant_doctor`](https://pub.dev/packages/grant_doctor).
   It lists what the app lacks for the grant packages it uses, with the lines
   to add, and exits with 1 when something is missing, so it can run in CI:

   ```bash
   flutter pub add dev:grant_doctor
   dart run grant_doctor
   ```

## Usage

### Check and request

```dart
import 'package:grant_camera/grant_camera.dart';

final status = await grant.camera.status();
if (!status.isUsable) {
  final result = await grant.camera.request();
  if (result.needsSettings) {
    // The system no longer asks: only the settings can change it.
    await grant.openAppSettings();
  }
}
```

- `status()` reads the state without showing anything.
- `request()` shows the system dialog when the system still can. The result
  has the new status and `dialog`: `shown`, `notShown`, or `unknown` (the
  web does not tell, nor iOS 27 when it asks about location at all times
  from "while in use").
- `result.needsSettings` is true when the status is `denied` and no dialog
  was shown: only the settings can change it now. On the web, pages cannot
  open the browser's settings (`openAppSettings()` returns false), so tell
  the user to allow it in the site settings.
- `result.isUsable` is `result.status.isUsable`.
- A request that shows the dialog reports `shown`, even when the user's
  answer means the system will not ask again (on iOS and the web after a
  denial, on Android after a second denial). The next request shows no
  dialog and reports it with `needsSettings`.

### Explaining, asking and the settings in one call

`ensure()` runs the usual flow and returns the status at the end. The app
keeps its own UI: it shows the explanation and the settings prompt in the
two callbacks.

```dart
import 'package:grant_camera/grant_camera.dart';

final status = await grant.camera.ensure(
  explain: (reason) async {
    // Explain why the app needs the camera. Return false to not ask.
    return true;
  },
  openSettings: (canOpen) async {
    // Only the settings can change it now. Return true to open them
    // (canOpen is false on the web: tell the user where to allow it).
    return canOpen;
  },
);
if (status.isUsable) {
  // Use the camera.
}
```

1. A usable, `restricted` or `unsupported` status is returned at once.
2. `explain` is called before asking: with `ExplainReason.firstTime` when
   the app has not asked yet, and with `ExplainReason.afterDenial` when
   Android suggests explaining after the user declined
   (`shouldShowRationale()`). Returning false ends there, without asking.
3. The permission is requested.
4. If only the settings can change it (`needsSettings`), `openSettings` is
   called. Returning true opens the permission's own settings screen (such
   as notifications) or the app's page, and the status is read again once
   the user is back.

Leave out either callback to skip that step. `ensure()` is on every
permission with `request()`; it uses the request's default options.

### Statuses

| Status | Meaning |
| --- | --- |
| `notDetermined` | Not asked yet: `request()` can show the dialog. |
| `granted` | Allowed. |
| `denied` | Declined, or turned off in the settings. |
| `restricted` | Not available to the app (parental controls, device management). |
| `limited` | Allowed in part: some photos or contacts, approximate location, write-only calendar. |
| `provisional` | iOS provisional notifications, delivered quietly. |
| `unsupported` | The permission does not exist on this platform or OS version. |

`status.isUsable` is true for `granted`, `limited` and `provisional`.

### Settings-only permissions

Permissions that the user can only allow on a settings screen have
`openSettings()` instead of `request()`. It opens the screen, waits until
the user comes back to the app and returns the status then:

```dart
import 'package:grant_overlay/grant_overlay.dart';

final status = await grant.overlay.openSettings();
```

Notifications have both `request()` and `openSettings()`. Code that handles
any permission can check for `SettingsScreenPermission`, which every
permission with `openSettings()` implements.

### Service status

Permissions whose feature can be off on its own (location, Bluetooth,
Wi-Fi, ...) have `serviceStatus()`: `enabled`, `disabled`, `notAvailable`,
`unknown` or `unsupported`.

```dart
import 'package:grant_location/grant_location.dart';

if (await grant.location.serviceStatus() == ServiceStatus.disabled) {
  // Ask the user to turn on location services.
}
```

`openServiceSettings()` opens the settings screen of the feature on Android
and completes when the user comes back (false on iOS and the web, where apps
cannot open it).

Bluetooth, and location with `grant_location_gms`, can ask the user to turn
the feature on: `requestServiceEnable()` returns a `ServiceEnableResult`
(`enabled`, `declined`, `settingsOpened`, `notAvailable`, `notShown` or
`unsupported`). Both are Android only.

### Opening the app's settings

`grant.openAppSettings()` opens the app's page in the system settings and
completes when the user comes back. It returns false if the page could not
be opened (always on the web).

### Watching for changes

`statusChanges` emits the status whenever it changes, for example after the
user changed it in the system settings. It is read again each time the app
comes back to the foreground, and on OS notifications where the platform has
them (location and Bluetooth on iOS, the Permissions API on the web).

`serviceStatusChanges` emits the service status now and whenever it changes
(location, Bluetooth and Wi-Fi broadcasts on Android).

Both streams need the Flutter binding and app lifecycle events (they call
`WidgetsFlutterBinding.ensureInitialized()`), so listen to them in the main
isolate, not in a background isolate. A hot restart is safe whether or not
the app listens again: the native watchers of the previous run drop their
events, and they are stopped the first time the app listens to one of the
streams again.

```dart
import 'package:grant_location/grant_location.dart';

final subscription = grant.location.serviceStatusChanges.listen((status) {
  // Update the UI.
});
```

### Explaining before asking (Android)

`shouldShowRationale()` is true on Android once the user has declined a
permission and the app should explain why it needs it before asking again.
It is false again after the user declined for good (Android then shows no
dialog), and always false on iOS and the web. When it is true, `ensure()`
calls its `explain` callback with `ExplainReason.afterDenial`.

### Setup errors

Calls throw `GrantConfigurationException` when the app is not set up for a
permission, such as a missing Info.plist usage description, manifest entry
or Xcode capability. The message says what to add.
[`grant_doctor`](https://pub.dev/packages/grant_doctor) finds these before
the app runs.

## Testing

`package:grant/testing.dart` replaces every permission with a fake, so app
tests reproduce any state without the OS. A permission the test did not set
up throws, so tests never reach the OS.

Add `grant` as a dev dependency to import it:

```bash
flutter pub add dev:grant
```

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_camera/grant_camera.dart';

void main() {
  late FakeGrant fake;

  setUp(() {
    GrantTesting.install(fake = FakeGrant()
      ..setStatus(grant.camera, PermissionStatus.notDetermined)
      ..onRequest(
        grant.camera,
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.notShown,
        ),
      ));
  });
  tearDown(GrantTesting.reset);

  test('offers the settings when the system no longer asks', () async {
    final result = await grant.camera.request();
    expect(result.dialog, PromptDialog.notShown);
    expect(fake.requestCount(grant.camera), 1);
  });
}
```

`FakeGrant` also sets service statuses (`setServiceStatus`), the status after
a settings screen (`onOpenSettings`) or after the app's settings
(`statusAfterAppSettings`), and records every call (`calls`, `callCount`).
`emitStatus` and `emitServiceStatus` change a status as the user would and
emit it on `statusChanges` and `serviceStatusChanges`. The other calls have
their own setters, such as `setShouldShowRationale`, `onRequestServiceEnable`
and `onRequestMore`.

## Platform limits

### iOS

- iOS shows each dialog once. After that, `request()` returns the status
  with `dialog: notShown`, and only the settings can change it. The
  exceptions are noted in their packages: write-only calendar access can be
  raised to full access, provisional notifications to normal ones, location
  at all times asks in two steps, and local network checks again on every
  request (the dialog still shows once).
- Some permissions need an Xcode capability (Siri, HomeKit, HealthKit,
  Communication Notifications for Focus status). Without it, the call
  throws `GrantConfigurationException`.

### Android

- Android does not report whether a permission was ever requested, so the
  packages remember their own requests, in a file that is left out of
  backups (Android restores app data on a new device, but not the
  permissions). A permission the user turned off in the settings without a
  request reads as `notDetermined`.
- Permissions that need several manifest entries (contacts, phone, SMS,
  ...) are `granted` only when every declared one is granted.

### Web

- The browser does not tell whether it showed a prompt: a request that
  starts from `notDetermined` returns `dialog: unknown`.
- Without the Permissions API, a status that the browser cannot read
  without asking is `notDetermined`.

## How it works

- **iOS:** each package has a small `@objc` Swift class that calls the
  framework of its permission. Dart calls it through FFIgen-generated
  Objective-C bindings. Results come back through a C callback, and change
  events (for `statusChanges` and `serviceStatusChanges`) are posted to a
  Dart port.
- **Android:** runtime permission requests go through a Java class in this
  package; packages with their own state to read (settings-only permissions,
  service status) add a small Java class. Dart calls them through
  JNIgen-generated bindings.
- **Web:** plain Dart with [`package:web`](https://pub.dev/packages/web).

## License

MIT
