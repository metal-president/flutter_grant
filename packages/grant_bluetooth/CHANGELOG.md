## 0.4.1

- A `requestServiceEnable()` made while another is in progress, such as after a double tap, does not ask again: it returns the same result.
- Docs: the README says what the `explain` and `openSettings` callbacks get.
- Requires grant 0.4.3.

## 0.4.0

- Requires grant 0.4.0.
- Setup: `BLUETOOTH_SCAN` is listed with `android:usesPermissionFlags="neverForLocation"`, which grant_doctor suggests too. The README says what the flag leaves out, when location is still needed, and when to add `BLUETOOTH_ADMIN` (Android 11 and earlier).
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on Android 17.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_bluetooth` to `com.t_tech_app.grant_bluetooth`. Keep rules that name the old package need the new name.
- **Breaking:** `requestServiceEnable()` returns a `ServiceEnableResult` instead of a `ServiceStatus`: `enabled`, `declined`, `settingsOpened` (no dialog, so the Bluetooth settings opened, and Bluetooth is still off), `notAvailable`, `notShown` or `unsupported`.
- iOS: `statusChanges` and `serviceStatusChanges` survive a hot restart, with or without listening again.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `grant.bluetooth.requestServiceEnable()`: asks the user to turn Bluetooth on (Android system dialog, with the Bluetooth settings as fallback).
- `serviceStatusChanges` and `openServiceSettings()`.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Bluetooth permission on iOS and Android, with `status()`, `request()` and `serviceStatus()`.
