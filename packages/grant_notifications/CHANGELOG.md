## 0.4.0

- Web: `statusChanges` follows the change events of the Permissions API, as the grant README says. Before, it read the status again only when the app came back to the foreground.
- Requires grant 0.4.0.
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on iOS 27.2 and Android 17.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_notifications` to `com.t_tech_app.grant_notifications`. Keep rules that name the old package need the new name.
- `grant.notifications` is a `SettingsScreenPermission`, so code that handles any permission can call its `openSettings()`.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `grant.notifications.openSettings()`: opens the app's notification settings.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Notifications permission on iOS, Android and the web, with `status()` and `request()`.
