# grant

Runtime permissions for Flutter apps, one package per permission, with one
Dart API on iOS, Android and the web. This package holds the shared types;
apps depend on the permission packages they use, such as
[`grant_camera`](https://pub.dev/packages/grant_camera), which re-export it.

```dart
final status = await grant.camera.ensure();
```

That one line reads the status, asks with the system dialog when the
permission is not usable yet, and returns the status at the end. Pass your
own dialogs, and the same call also explains the permission and sends the
user to the settings when only they can change it:

```dart
final status = await grant.camera.ensure(
  explain: showExplanation, // Your "why the app needs the camera" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
```

Each callback is the app's own dialog and returns whether to go on, so the
app keeps its look and wording.

| iOS 27.2 (Simulator) | Android 17 (Emulator) |
| --- | --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/camera_ios.png" alt="The camera dialog on iOS 27.2" width="300"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/camera_android.png" alt="The camera dialog on Android 17" width="300"> |

- **One call for the whole flow:** `ensure()` checks, explains, asks, offers
  the settings and reads the status again once the user is back, on every
  permission (settings-only ones explain and open their screen). See
  [what it replaces](#explaining-asking-and-the-settings-in-one-call).
- **Setup that tells you what is missing:**
  [`grant_doctor`](https://pub.dev/packages/grant_doctor) prints the
  Info.plist keys, manifest entries and Xcode capabilities the app lacks,
  with the lines to add. A call that runs without them throws
  `GrantConfigurationException` with the same hint, instead of letting iOS
  end the app.
- **One API:** `grant.camera.status()`, `grant.camera.request()`,
  `grant.overlay.openSettings()`, `grant.location.serviceStatus()` and
  `grant.openAppSettings()`, on every platform.
- **Tells whether a dialog was shown:** a request result says whether the
  system showed its dialog, so an app knows when only the settings can
  change a permission (Android's "Don't ask again" included).
- **One package per permission:** an app links only the permission APIs of
  the packages it uses, so it never carries code (or App Store review
  questions) for permissions it does not ask for.
- **Settings-only permissions:** permissions that the user allows on a
  settings screen (battery optimization, all files access, exact alarms,
  display over other apps, ...) open that screen and report the status once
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

> **Status:** 0.4.x. Breaking changes come with a new minor version (0.5.0).

## Contents

- [Platform support](#platform-support)
- [Choosing packages](#choosing-packages)
- [Getting started](#getting-started)
- [Usage](#usage)
  - [Explaining, asking and the settings in one call](#explaining-asking-and-the-settings-in-one-call)
    - [When no dialog follows the explanation](#when-no-dialog-follows-the-explanation)
  - [Check and request](#check-and-request)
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
web, pages must be served over HTTPS (or from localhost), as browsers
allow these APIs only in
[secure contexts](https://developer.mozilla.org/en-US/docs/Web/Security/Defenses/Secure_Contexts).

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

## Choosing packages

Some features need more than one package, and some need none:

| To | Add |
| --- | --- |
| Record video with sound | [`grant_camera`](https://pub.dev/packages/grant_camera) and [`grant_microphone`](https://pub.dev/packages/grant_microphone) |
| Save photos and videos to the library | [`grant_photos`](https://pub.dev/packages/grant_photos) (`grant.photosAdd` only adds) |
| Let the user pick photos | Nothing: the system photo pickers need no permission |
| Recognize live speech | [`grant_microphone`](https://pub.dev/packages/grant_microphone), and [`grant_speech`](https://pub.dev/packages/grant_speech) on iOS |
| Use location in the background | [`grant_location_always`](https://pub.dev/packages/grant_location_always) (re-exports `grant_location`), and [`grant_location_gms`](https://pub.dev/packages/grant_location_gms) to ask to turn location on (Android) |
| Connect to Bluetooth devices | [`grant_bluetooth`](https://pub.dev/packages/grant_bluetooth), and [`grant_location`](https://pub.dev/packages/grant_location) to look for devices on Android 11 and earlier |
| Find devices on the local network | [`grant_local_network`](https://pub.dev/packages/grant_local_network) |
| Ring alarms or show reminders at an exact time | [`grant_notifications`](https://pub.dev/packages/grant_notifications), and on Android [`grant_exact_alarm`](https://pub.dev/packages/grant_exact_alarm) (with [`grant_full_screen_intent`](https://pub.dev/packages/grant_full_screen_intent) for full-screen alarms) |
| Count steps or read activity | [`grant_motion`](https://pub.dev/packages/grant_motion) (the device's sensors) or [`grant_health`](https://pub.dev/packages/grant_health) (HealthKit, Health Connect) |
| Build a calling or SMS app (Android) | [`grant_phone`](https://pub.dev/packages/grant_phone), [`grant_sms`](https://pub.dev/packages/grant_sms), and [`grant_contacts`](https://pub.dev/packages/grant_contacts) for names |
| Read calendar events and reminders | [`grant_calendar`](https://pub.dev/packages/grant_calendar), and [`grant_reminders`](https://pub.dev/packages/grant_reminders) on iOS |

Where packages work together, their READMEs link to each other under
"Related packages".

## Getting started

1. Add the packages of the permissions your app uses:

   ```bash
   flutter pub add grant_camera grant_location
   ```

2. Do the setup each package lists in its README:

   - **iOS:** add the usage description to `ios/Runner/Info.plist`, such as
     `NSCameraUsageDescription`. Without it, the call throws
     `GrantConfigurationException` instead of letting iOS end the app (see
     [Requesting access to protected resources](https://developer.apple.com/documentation/uikit/requesting-access-to-protected-resources)).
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

### Explaining, asking and the settings in one call

`ensure()` runs the whole flow and returns the status at the end. The app
keeps its own UI: it shows the explanation and the settings prompt in the
two callbacks, and each returns whether to go on.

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

What the user sees, from the one call:

| | 1. `explain` (the app's dialog) | 2. The system dialog | 3. `openSettings` (the app's dialog, once only the settings can change it) |
| --- | --- | --- | --- |
| iOS 27.2 (Simulator) | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/ensure_explain_ios.png" alt="The app's explanation on iOS 27.2" width="200"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/camera_ios.png" alt="The camera dialog on iOS 27.2" width="200"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/ensure_settings_ios.png" alt="The app's settings prompt on iOS 27.2" width="200"> |
| Android 17 (Emulator) | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/ensure_explain_android.png" alt="The app's explanation on Android 17" width="200"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/camera_android.png" alt="The camera dialog on Android 17" width="200"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/ensure_settings_android.png" alt="The app's settings prompt on Android 17" width="200"> |

The app's dialogs here come from the
[example app](https://github.com/metal-president/flutter_grant/tree/main/example).

1. A usable, `restricted` or `unsupported` status is returned at once. The
   exception is write-only calendar access (`limited`), which
   `grant.calendar.ensure()` asks to raise to full access, without calling
   `explain`.
2. `explain` is called before asking: with `ExplainReason.firstTime` when
   the app has not asked yet, and with `ExplainReason.afterDenial` when
   Android suggests explaining after the user declined
   (`shouldShowRationale()`). Returning false ends there, without asking.
   The system may still show no dialog after it: see
   [When no dialog follows the explanation](#when-no-dialog-follows-the-explanation).
3. The permission is requested.
4. If only the settings can change it (`needsSettings`), `openSettings` is
   called. Returning true opens the permission's own settings screen (such
   as notifications) or the app's page, and the status is read again once
   the user is back.

After a double tap, or when two screens ask at the same time, each dialog
shows once: a call made while `ensure()` of the same permission is in
progress shows nothing and returns the same result. Only the callbacks of
the first call are used. The code after each of the calls still runs, so
guard what must happen once, such as opening a screen.

On the web, calls share a result only until the browser is asked: a browser
may leave a prompt that the user ignores without an answer, so a later call
starts over. So does a call on iOS when the app was in the background since
iOS was asked, as iOS may never answer then, or while the settings are open
beside the app.

The callbacks must return a future that always completes: until it does,
every `ensure()` of the permission waits. `showDialog` returns null when the
user closes the dialog without a button, so treat null as false. It never
completes when the app replaces the `Navigator` below the dialog (such as a
new `MaterialApp` after signing out), so close the dialog first. The
callbacks must not wait for `ensure()` of the same permission either, nor for
one of another permission whose callback waits for this one: a call from the
callback itself throws a `StateError` then, and one from a button of the
dialog would wait forever. Debug builds print a message when a call waits for
a callback that has been running for a while.

Leave out either callback to skip that step. `ensure()` uses the request's
default options. Settings-only permissions have an `ensure()` of their own:
see [Settings-only permissions](#settings-only-permissions).

Without `ensure()`, the flow written with the step-by-step calls below looks
like this. Only `ensure()` shares a double tap: here, the app's own dialogs
show once per tap.

```dart
import 'package:flutter/foundation.dart';
import 'package:grant_camera/grant_camera.dart';

var status = await grant.camera.status();
if (!status.isUsable &&
    status != PermissionStatus.restricted &&
    status != PermissionStatus.unsupported) {
  final firstTime = status == PermissionStatus.notDetermined;
  if (firstTime || await grant.camera.shouldShowRationale()) {
    final reason = firstTime
        ? ExplainReason.firstTime
        : ExplainReason.afterDenial;
    if (!await showExplanation(reason)) return;
  }
  final result = await grant.camera.request();
  status = result.status;
  if (result.needsSettings && await offerSettings(!kIsWeb) && !kIsWeb) {
    await grant.openAppSettings();
    status = await grant.camera.status();
  }
}
```

#### When no dialog follows the explanation

`explain` comes before every request that may show the system dialog. Where
grant cannot tell whether the system shows it, it explains anyway, since a
dialog that comes without an explanation may be declined for good. So the
system may show no dialog after `explain`:

- on the web (browsers may answer without asking);
- for `grant.localNetwork` and `grant.homeKit` on iOS (the status is only
  grant's record of whether it asked, and other code of the app may already
  have made iOS ask), and for `grant.locationAlways` on iOS from "while in
  use" (iOS ignores it during "Allow Once");
- on Android while another permission of the same
  [Android permission group](https://developer.android.com/guide/topics/permissions/overview#groups)
  is allowed, or was declined without a suggested explanation (Android may
  answer without a dialog), including a permission of another grant
  package, such as Bluetooth and nearby Wi-Fi.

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
  from "while in use", nor iOS 27.2 and later when an app tracking request
  with a prompt option leaves the status `denied`).
- A `request()` made while the same one (with the same options, if it takes
  any) is in progress does not ask again: both return the same result, so a
  double tap shows one dialog. Once it has ended, a new call asks again. On
  the web every call goes to the browser. The other calls that ask for more
  of a permission, `grant.location.requestPrecise()` and
  `grant.photos.presentLimitedPicker()`, work the same way.
- `result.needsSettings` is true when the status is `denied` and no dialog
  was shown: only the settings can change it now. On the web, pages cannot
  open the browser's settings (`openAppSettings()` returns false), so tell
  the user to allow it in the site settings.
- `result.isUsable` is `result.status.isUsable`.
- A request that shows the dialog reports `shown` (`unknown` on the web),
  even when the user's answer means the system will not ask again (on iOS
  and the web after a denial, on Android after a second denial). The next
  request shows no dialog and reports it with `needsSettings`. Android 16
  and earlier have a limit: see [Platform limits](#android).

### Statuses

| Status | Meaning |
| --- | --- |
| `notDetermined` | Not asked yet: `request()` can show the dialog. |
| `granted` | Allowed. |
| `denied` | Declined, or turned off in the settings. On Android, also a one-time permission that ended (see below). |
| `restricted` | Not available to the app (parental controls, device management). |
| `limited` | Allowed in part: some photos or contacts, approximate location, write-only calendar. |
| `provisional` | iOS provisional notifications, delivered quietly. |
| `unsupported` | The permission does not exist on this platform or OS version. |

`status.isUsable` is true for `granted`, `limited` and `provisional`.

One-time permissions are usable while they last: "Allow Once" for location
on iOS
([Apple](https://developer.apple.com/documentation/uikit/requesting-access-to-protected-resources)),
and "Only this time" for location, the camera and the microphone on Android
11 and later
([Android](https://developer.android.com/training/permissions/requesting#one-time)).
Once one ends, iOS reads `notDetermined` again. Android reads `denied`, but its next request shows the dialog again, so
base the settings prompt on `needsSettings` after a request rather than on
`denied` alone, as `ensure()` does.

### Settings-only permissions

Permissions that the user can only allow on a settings screen have
`openSettings()` instead of `request()`. It opens the screen, waits until
the user comes back to the app and returns the status then:

```dart
import 'package:grant_overlay/grant_overlay.dart';

final status = await grant.overlay.openSettings();
```

On Android, a call made while the same screen is open, such as after a
double tap, does not open it again: it returns the same result. The same
goes for `openServiceSettings()` and `grant.openAppSettings()`, described
below. On iOS, a double tap that calls `grant.openAppSettings()` twice opens
the page once, and both calls return true once the user is back.

Their `ensure()` returns at once when the permission is usable,
`restricted` or `unsupported`. Otherwise it calls `explain` before leaving
the app (return false to stay), opens the screen and returns the status once
the user is back. As above, a call made in the meantime shares its result:

```dart
import 'package:grant_overlay/grant_overlay.dart';

final status = await grant.overlay.ensure(
  explain: showSettingsExplanation, // Your "allow it on the next screen" dialog.
);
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
`unsupported`). Both are Android only. A call made while the same one is in
progress does not ask again: it returns the same result.

### Opening the app's settings

`grant.openAppSettings()` opens the app's page in the system settings and
completes when the user comes back. It returns false if the page could not
be opened (always on the web).

### Watching for changes

`statusChanges` emits the status whenever it changes, for example after the
user changed it in the system settings. It is read again each time the app
comes back to the foreground, and on OS notifications where the platform has
them (location and Bluetooth on iOS; camera, microphone, location and
notifications on the web, through the Permissions API).

`serviceStatusChanges` emits the service status now and whenever it changes.
It is read again each time the app comes back to the foreground, on the
location and Bluetooth notifications on iOS, and on the location, Bluetooth
and Wi-Fi broadcasts on Android.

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
permission and the app should
[explain why it needs it](https://developer.android.com/training/permissions/requesting#explain)
before asking again. It is false again after the user
[declined for good](https://developer.android.com/training/permissions/requesting#handle-denial)
(Android then shows no dialog), and always false on iOS and the web. When
it is true, `ensure()` calls its `explain` callback with
`ExplainReason.afterDenial`.

### Setup errors

Calls throw `GrantConfigurationException` when the app is not set up for a
permission. The message says what to add. Which calls throw depends on what
is missing:

- An Info.plist usage description: the calls that ask (`request()`, and
  `ensure()` when it asks), instead of letting iOS end the app. `status()`
  still reads the status.
- An Xcode capability (Siri, HomeKit, HealthKit, Communication
  Notifications for Focus status): `status()` and `request()`.
- An Android manifest entry: `status()` and `shouldShowRationale()` as well
  as the calls that ask or open the settings, since the status depends on
  which permissions the app declares.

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
(`statusAfterAppSettings`), and records the calls (`calls`, `callCount`). A
call that shares the result of one in progress, as after a double tap, is not
recorded. `emitStatus` and `emitServiceStatus` change a status as the user
would and emit it on `statusChanges` and `serviceStatusChanges`. The other
calls have their own setters, such as `setShouldShowRationale`,
`onRequestServiceEnable` and `onRequestMore`.

## Platform limits

### iOS

- iOS shows each dialog once
  ([Apple](https://developer.apple.com/documentation/uikit/requesting-access-to-protected-resources)).
  After that, `request()` returns the status with `dialog: notShown`, and
  only the settings can change it. The
  exceptions are noted in their packages: write-only calendar access can be
  raised to full access, provisional notifications to normal ones, location
  asks again once an "Allow Once" permission ends, location at all times
  can still ask about always access after "while in use", app tracking
  with a prompt option can ask again on iOS 27.2 and later (in the EU, a
  year after the answer), and local network checks again on every request
  (the dialog still shows once).
- Some permissions need an Xcode capability (Siri, HomeKit, HealthKit,
  Communication Notifications for Focus status). Without it, `status()` and
  `request()` throw `GrantConfigurationException`: the packages read the
  app's entitlements first.

### Android

- Android does not report whether a permission was ever requested, so the
  packages remember their own requests, in a file that is left out of
  [backups](https://developer.android.com/identity/data/autobackup):
  restored on a new device, the record would make permissions never asked
  there read as `denied`. A permission the user turned off in
  the settings without a request reads as `notDetermined`.
- Android does not report whether it showed the dialog either, and may
  [answer a request on its own](https://developer.android.com/training/permissions/requesting#handle-denial),
  so the packages watch the app while the request runs:
  - Android 17 and later do not start the permission screen when they will
    not ask, so a request that leaves a permission `denied` reports
    `dialog` exactly, when the app has the focus as it asks (as after a
    tap in the app).
  - Earlier versions start the permission screen for every request, and
    close it on their own within a fraction of a second when they do not
    ask. A request reports `shown` when the screen stayed in front of the
    app for half a second or more, which the user needs to read and answer
    the dialog, or when Android suggests an explanation before or after the
    request (it does so only while it still asks).
  - A request that Android grants without a dialog, because another
    permission of the same
    [group](https://developer.android.com/guide/topics/permissions/overview#groups)
    is allowed (for example `BLUETOOTH_CONNECT` after `BLUETOOTH_SCAN`),
    reports `notShown`.

  On Android 16 and earlier, a user who answers within half a second can
  get `notShown`, and with `denied`, `needsSettings` is then true although
  Android may still ask. On a slow device, Android may take longer than
  that to answer on its own and the request reports `shown`; the next
  request reports `needsSettings`. On Android 17 and later, only a request
  that ends with every permission allowed uses the half-second rule.
- Permissions that need several manifest entries (contacts, phone, SMS,
  ...) are `granted` only when every declared one is granted.

### Web

- The browser does not tell whether it showed a prompt: a request that
  starts from `notDetermined` returns `dialog: unknown`.
- Without the
  [Permissions API](https://developer.mozilla.org/en-US/docs/Web/API/Permissions_API),
  a status that the browser cannot read without asking is `notDetermined`.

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
