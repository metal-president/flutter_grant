## 0.4.0

- Requires grant 0.4.0.
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_local_network` to `com.t_tech_app.grant_local_network`. Keep rules that name the old package need the new name.
- iOS: the answer is kept in a file that is left out of backups, instead of UserDefaults. A value restored on a new device made `status()` return an answer given on another device.
- Docs: on iOS, `status()` returns the answer of the last request, so a change in the settings shows only after the next `request()`.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Local network permission on iOS and Android, with `status()` and `request()`.
