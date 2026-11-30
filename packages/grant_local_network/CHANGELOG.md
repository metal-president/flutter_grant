## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_local_network` to `com.t_tech_app.grant_local_network`. Keep rules that name the old package need the new name.
- iOS: the answer is kept in a file that is left out of backups, instead of UserDefaults. A value restored on a new device made `status()` return an answer given on another device. Values saved by 0.2 are not carried over, since a restored one cannot be told from one written on the device: after the update, `status()` is `notDetermined` until the next `request()`.
- Docs: on iOS, `status()` returns the answer of the last request, so a change in the settings shows only after the next `request()`.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Local network permission on iOS and Android, with `status()` and `request()`.
