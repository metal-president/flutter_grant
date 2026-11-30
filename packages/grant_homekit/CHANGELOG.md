## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_homekit` to `com.t_tech_app.grant_homekit`. Keep rules that name the old package need the new name.
- iOS: whether the app asked is kept in a file that is left out of backups, instead of UserDefaults. A value restored on a new device made `status()` start HomeKit there, which can show the dialog.
- Requires grant 0.3.0.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: HomeKit permission on iOS, with `status()` and `request()`.
