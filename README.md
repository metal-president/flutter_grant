# grant

Runtime permissions for Flutter apps, one package per permission. An app
depends only on the permissions it uses, so only those permission APIs are
linked into it. Built on FFI (iOS) and JNI (Android), with no platform
channels.

> Work in progress: not published yet.

| Package | Description |
| --- | --- |
| [`grant`](packages/grant) | Shared types, re-exported by every permission package, and opening the app's settings. |
| [`grant_all_files`](packages/grant_all_files) | All files access (Android only; iOS reports it as unsupported). |
| [`grant_app_tracking`](packages/grant_app_tracking) | App tracking (App Tracking Transparency) (iOS only; Android reports it as unsupported). |
| [`grant_battery_optimization`](packages/grant_battery_optimization) | Battery optimization exemption (Android only; iOS reports it as unsupported). |
| [`grant_bluetooth`](packages/grant_bluetooth) | Bluetooth. |
| [`grant_calendar`](packages/grant_calendar) | Calendar. |
| [`grant_camera`](packages/grant_camera) | Camera. |
| [`grant_contacts`](packages/grant_contacts) | Contacts. |
| [`grant_exact_alarm`](packages/grant_exact_alarm) | Exact alarm (Android only; iOS reports it as unsupported). |
| [`grant_focus_status`](packages/grant_focus_status) | Focus status (iOS only; Android reports it as unsupported). |
| [`grant_full_screen_intent`](packages/grant_full_screen_intent) | Full-screen intent notification (Android only; iOS reports it as unsupported). |
| [`grant_health`](packages/grant_health) | Health data. |
| [`grant_homekit`](packages/grant_homekit) | HomeKit (iOS only; Android reports it as unsupported). |
| [`grant_install_packages`](packages/grant_install_packages) | Install unknown apps (Android only; iOS reports it as unsupported). |
| [`grant_local_network`](packages/grant_local_network) | Local network. |
| [`grant_location`](packages/grant_location) | Location permission (while the app is in use) for Flutter apps. |
| [`grant_location_always`](packages/grant_location_always) | Background (always) location. |
| [`grant_media_library`](packages/grant_media_library) | Music library. |
| [`grant_microphone`](packages/grant_microphone) | Microphone. |
| [`grant_motion`](packages/grant_motion) | Motion and fitness activity. |
| [`grant_nearby_wifi`](packages/grant_nearby_wifi) | Nearby Wi-Fi devices (Android only; iOS reports it as unsupported). |
| [`grant_notification_policy`](packages/grant_notification_policy) | Notification policy (Do Not Disturb) access (Android only; iOS reports it as unsupported). |
| [`grant_notifications`](packages/grant_notifications) | Notification. |
| [`grant_overlay`](packages/grant_overlay) | Display over other apps (Android only; iOS reports it as unsupported). |
| [`grant_phone`](packages/grant_phone) | Phone (Android only; iOS reports it as unsupported). |
| [`grant_photos`](packages/grant_photos) | Photos and videos. |
| [`grant_reminders`](packages/grant_reminders) | Reminders (iOS only; Android reports it as unsupported). |
| [`grant_siri`](packages/grant_siri) | Siri (iOS only; Android reports it as unsupported). |
| [`grant_sms`](packages/grant_sms) | SMS (Android only; iOS reports it as unsupported). |
| [`grant_speech`](packages/grant_speech) | Speech recognition (iOS only; Android reports it as unsupported). |

Requires Flutter 3.50 or later.

This repository is a [Dart pub workspace](https://dart.dev/tools/pub/workspaces).
See [docs/development.md](docs/development.md) to get started and
[docs/releasing.md](docs/releasing.md) for the release steps.

Licensed under the MIT License.
