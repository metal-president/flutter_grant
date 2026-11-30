## 0.3.0

- iOS: `statusChanges` and `serviceStatusChanges` survive a hot restart, with or without listening again.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `serviceStatusChanges` and `openServiceSettings()`, shared with `grant.location`.
- iOS: `statusChanges` follows authorization changes from the system.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Location at all times (background location) permission on iOS and Android, with `status()`, `request()` and `serviceStatus()`.
