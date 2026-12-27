## 0.4.1

- `withIosTypes()` with the same types returns equal permissions, so requests for them at the same time ask once.
- Docs: the step-by-step example chooses the HealthKit types before it reads the status, as iOS needs. Before, it threw an `ArgumentError` on iOS.
- Docs: the examples read the heart rate on both platforms. Before, they chose steps on iOS and the heart rate permission on Android.
- Docs: the README says what the `explain` and `openSettings` callbacks get.
- Requires grant 0.4.3.

## 0.4.0

- iOS: `status()` and `request()` read the app's entitlements first and throw `GrantConfigurationException` without the HealthKit capability, as the README says. Before, only the error text that HealthKit reports led to the exception; that match stays for when the entitlements cannot be read.
- Requires grant 0.4.0.
- Docs: iOS 27 lets the user allow limited or full history, which the status does not show.
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_health` to `com.t_tech_app.grant_health`. Keep rules that name the old package need the new name.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Health data permission on iOS and Android, with `status()`, `request()` and `serviceStatus()`.
