# grant monorepo

Runtime permissions for Flutter apps, one package per permission. Add the
package of each permission your app needs; [`grant`](packages/grant)
documents the shared API.

One call checks the permission, explains it with the app's own dialog, asks
with the system dialog and offers the settings when only they can change
it:

```dart
final status = await grant.camera.ensure(
  explain: showExplanation, // Your "why the app needs the camera" dialog.
  openSettings: offerSettings, // Your "open the settings?" dialog.
);
```

| iOS 27.2 (Simulator) | Android 17 (Emulator) |
| --- | --- |
| <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/camera_ios.png" alt="The camera dialog on iOS 27.2" width="300"> | <img src="https://raw.githubusercontent.com/metal-president/flutter_grant/main/docs/images/camera_android.png" alt="The camera dialog on Android 17" width="300"> |

- **One call for the whole flow:** `ensure()` checks, explains, asks,
  offers the settings and reads the status again once the user is back.
- **Setup that tells you what is missing:**
  [`grant_doctor`](packages/grant_doctor) prints the Info.plist keys,
  manifest entries and Xcode capabilities the app lacks, with the lines to
  add.
- **Tells whether a dialog was shown:** a request result says whether the
  system showed its dialog, so an app knows when only the settings can
  change a permission (Android's "Don't ask again" included).
- **One package per permission:** an app links only the permission APIs of
  the packages it uses.
- **Testable:** `package:grant/testing.dart` replaces every permission with
  a fake, so app tests reproduce any state without the OS.
- **No platform channels:** FFI on iOS, JNI on Android and `package:web` on
  the web.

## Packages

| Package | Description | Platforms |
| --- | --- | --- |
| [`grant`](packages/grant) | Shared types, testing fakes and opening the app's settings. Re-exported by every package. | iOS, Android, web |
| [`grant_all_files`](packages/grant_all_files) | All files access permission. | Android |
| [`grant_app_tracking`](packages/grant_app_tracking) | App tracking (App Tracking Transparency) permission. | iOS |
| [`grant_battery_optimization`](packages/grant_battery_optimization) | Battery optimization exemption. | Android |
| [`grant_bluetooth`](packages/grant_bluetooth) | Bluetooth permission. | iOS, Android |
| [`grant_calendar`](packages/grant_calendar) | Calendar permission. | iOS, Android |
| [`grant_camera`](packages/grant_camera) | Camera permission. | iOS, Android, web |
| [`grant_contacts`](packages/grant_contacts) | Contacts permission. | iOS, Android |
| [`grant_doctor`](packages/grant_doctor) | Command-line check of an app's setup (Info.plist, AndroidManifest, Xcode capabilities) for the grant packages it uses. A dev dependency. | (tool) |
| [`grant_exact_alarm`](packages/grant_exact_alarm) | Exact alarms permission. | Android |
| [`grant_focus_status`](packages/grant_focus_status) | Focus status permission. | iOS |
| [`grant_full_screen_intent`](packages/grant_full_screen_intent) | Full-screen notifications (full-screen intents) permission. | Android |
| [`grant_health`](packages/grant_health) | Health data permission. | iOS, Android |
| [`grant_homekit`](packages/grant_homekit) | HomeKit permission. | iOS |
| [`grant_install_packages`](packages/grant_install_packages) | Install unknown apps permission. | Android |
| [`grant_local_network`](packages/grant_local_network) | Local network permission. | iOS, Android |
| [`grant_location`](packages/grant_location) | Location (while in use) permission. | iOS, Android, web |
| [`grant_location_always`](packages/grant_location_always) | Location at all times (background location) permission. | iOS, Android |
| [`grant_location_gms`](packages/grant_location_gms) | Turning on location services with the Google Play services dialog (add-on for grant_location). | Android |
| [`grant_media_library`](packages/grant_media_library) | Media library (music and audio) permission. | iOS, Android |
| [`grant_microphone`](packages/grant_microphone) | Microphone permission. | iOS, Android, web |
| [`grant_motion`](packages/grant_motion) | Motion and fitness (activity recognition) permission. | iOS, Android, web |
| [`grant_nearby_wifi`](packages/grant_nearby_wifi) | Nearby Wi-Fi devices permission. | Android |
| [`grant_notification_policy`](packages/grant_notification_policy) | Do Not Disturb access (notification policy) permission. | Android |
| [`grant_notifications`](packages/grant_notifications) | Notifications permission. | iOS, Android, web |
| [`grant_overlay`](packages/grant_overlay) | Display over other apps permission. | Android |
| [`grant_phone`](packages/grant_phone) | Phone and call log permission. | Android |
| [`grant_photos`](packages/grant_photos) | Photo library permission. | iOS, Android |
| [`grant_reminders`](packages/grant_reminders) | Reminders permission. | iOS |
| [`grant_siri`](packages/grant_siri) | Siri permission. | iOS |
| [`grant_sms`](packages/grant_sms) | SMS and MMS permission. | Android |
| [`grant_speech`](packages/grant_speech) | Speech recognition permission. | iOS |

## Choosing packages

Some features need more than one package, and some need none:

| To | Add |
| --- | --- |
| Record video with sound | [`grant_camera`](packages/grant_camera) and [`grant_microphone`](packages/grant_microphone) |
| Save photos and videos to the library | [`grant_photos`](packages/grant_photos) (`grant.photosAdd` only adds) |
| Let the user pick photos | Nothing: the system photo pickers need no permission |
| Recognize live speech | [`grant_microphone`](packages/grant_microphone), and [`grant_speech`](packages/grant_speech) on iOS |
| Use location in the background | [`grant_location_always`](packages/grant_location_always) (re-exports `grant_location`), and [`grant_location_gms`](packages/grant_location_gms) to ask to turn location on (Android) |
| Connect to Bluetooth devices | [`grant_bluetooth`](packages/grant_bluetooth), and [`grant_location`](packages/grant_location) to look for devices on Android 11 and earlier |
| Find devices on the local network | [`grant_local_network`](packages/grant_local_network) |
| Ring alarms or show reminders at an exact time | [`grant_notifications`](packages/grant_notifications), and on Android [`grant_exact_alarm`](packages/grant_exact_alarm) (with [`grant_full_screen_intent`](packages/grant_full_screen_intent) for full-screen alarms) |
| Count steps or read activity | [`grant_motion`](packages/grant_motion) (the device's sensors) or [`grant_health`](packages/grant_health) (HealthKit, Health Connect) |
| Build a calling or SMS app (Android) | [`grant_phone`](packages/grant_phone), [`grant_sms`](packages/grant_sms), and [`grant_contacts`](packages/grant_contacts) for names |
| Read calendar events and reminders | [`grant_calendar`](packages/grant_calendar), and [`grant_reminders`](packages/grant_reminders) on iOS |

## Development

This repository is a [Dart pub workspace](https://dart.dev/tools/pub/workspaces).
The Flutter version is pinned with [FVM](https://fvm.app) (`.fvmrc`):

```bash
fvm flutter pub get
```

See [docs/development.md](docs/development.md) for development and
[docs/releasing.md](docs/releasing.md) for releases.

Licensed under the MIT License.
