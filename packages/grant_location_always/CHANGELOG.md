## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_location_always` to `com.t_tech_app.grant_location_always`. Keep rules that name the old package need the new name.
- iOS: whether the app asked for always access is kept in a file that is left out of backups, instead of UserDefaults. A value restored on a new device made the status read `denied` there before the app asked. Values saved by 0.2 are not carried over, since a restored one cannot be told from one written on the device: after the update, a declined request for always access reads `notDetermined` until the next `request()`.
- iOS: `statusChanges` and `serviceStatusChanges` survive a hot restart, with or without listening again.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `serviceStatusChanges` and `openServiceSettings()`, shared with `grant.location`.
- iOS: `statusChanges` follows authorization changes from the system.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Location at all times (background location) permission on iOS and Android, with `status()`, `request()` and `serviceStatus()`.
