## 0.4.2

- Docs: the README no longer points to a limit of the Android dialog inference, which grant 0.4.2 removes. Declining precise location on Android 12 and 12L reports `shown`, and `needsSettings` comes once Android no longer asks.
- Requires grant 0.4.2.

## 0.4.1

- Android 12 and 12L: the request also asks for approximate location (`ACCESS_COARSE_LOCATION`), since some releases of Android 12 ignore a request for precise location alone. Android adds that permission to every app that declares `ACCESS_FINE_LOCATION`, so the setup stays the same. The status is granted only once precise location is allowed.
- Before Android 13, the `GrantConfigurationException` for a missing `ACCESS_FINE_LOCATION` shows the line to add, with `android:maxSdkVersion="32"`.
- Requires grant 0.4.1.

## 0.4.0

- Requires grant 0.4.0.
- Docs: Wi-Fi scans need precise location on Android 13 and later too.
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does, and the topics list only Android.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on Android 17.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_nearby_wifi` to `com.t_tech_app.grant_nearby_wifi`. Keep rules that name the old package need the new name.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `serviceStatusChanges` and `openServiceSettings()` for Wi-Fi.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Nearby Wi-Fi devices permission on Android, with `status()`, `request()` and `serviceStatus()`.
