## 0.3.0

- Docs: on iOS, `status()` returns the answer of the last request, so a change in the settings shows only after the next `request()`.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Local network permission on iOS and Android, with `status()` and `request()`.
