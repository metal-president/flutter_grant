## 0.4.2

- Android: `requestPrecise()` reports the dialog that grant 0.4.2 detects: `shown` when the user keeps approximate location in the upgrade dialog, and `notShown` once Android no longer asks. Before, a declined upgrade without a sign of the dialog was `unknown`. The status stays `limited` in both cases.
- Requires grant 0.4.2.

## 0.4.1

- Android 12 and later: `requestPrecise()` shows the upgrade dialog also when Android would ignore a request for precise location alone.
- Android: when the user keeps approximate location after `requestPrecise()` and grant sees no sign of the dialog, `dialog` is `unknown` instead of `notShown`. Android may show the upgrade dialog without a sign that grant can read, and some devices stop asking after the first decline. The status stays `limited`.
- Setup: `ACCESS_FINE_LOCATION` alone is enough, since Android 12 and later add `ACCESS_COARSE_LOCATION` to every app that declares it, so the README and grant_doctor no longer ask for both. An app that needs approximate location only declares `ACCESS_COARSE_LOCATION` alone. Apps that declare both keep working.
- Requires grant 0.4.1.

## 0.4.0

- Web: after the user closes the browser's prompt, `request()` returns what the Permissions API reports (`notDetermined` while the browser can still ask), and `denied` only when the browser cannot tell. Before, it returned `denied` while `status()` read `notDetermined`.
- Web: `statusChanges` follows the change events of the Permissions API, as the grant README says.
- Requires grant 0.4.0.
- Docs: "Allow Once" on iOS, and the name "Location (while in use)".
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does.

## 0.3.3

- iOS 27: `request()` and `ensure()` wait for the answer. iOS 27 keeps the app active while the location dialog shows, so they returned `notDetermined` after 2 seconds with the dialog still on screen.
- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on iOS 27.2 and Android 17.

## 0.3.2

- README: the system location button of Android 17 and the Google Play rule for apps that target it, and what `onlyForLocationButton` does to `request()` and `requestPrecise()`.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_location` to `com.t_tech_app.grant_location`. Keep rules that name the old package need the new name.
- **Breaking:** on Android, `request()` while location is `limited` returns it without a dialog, as on iOS. `requestPrecise()` asks for precise location.
- iOS: `statusChanges` and `serviceStatusChanges` survive a hot restart, with or without listening again.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `grant.location.requestPrecise()`: asks for precise location when the user granted approximate location only (iOS temporary full accuracy with a purpose key; Android re-request).
- `serviceStatusChanges` and `openServiceSettings()` for location services.
- Android: `serviceStatus()` returns `notAvailable` on devices without location hardware.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Location permission on iOS, Android and the web, with `status()`, `request()` and `serviceStatus()`.
