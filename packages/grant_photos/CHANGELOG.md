## 0.4.1

- iOS: `presentLimitedPicker()` no longer crashes the app. PhotosUI, the system framework with the picker, was not linked, so the call crashed in an app started again after the user had allowed some photos only.
- iOS: `presentLimitedPicker()` completes once the picker has closed, and a call made while a picker is still closing waits for it. Before, calling it again as soon as it returned could open nothing and never complete.
- Docs: the README says what the `explain` and `openSettings` callbacks get.
- Requires grant 0.4.3.

## 0.4.0

- Requires grant 0.4.0.
- Docs: without `READ_MEDIA_VISUAL_USER_SELECTED`, Android 14 and later still offer selected photos, for the current session only: the status reads `granted`, then `denied` some time after the app goes to the background. The README and the setup note that grant_doctor prints say so.
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on iOS 27.2 and Android 17.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_photos` to `com.t_tech_app.grant_photos`. Keep rules that name the old package need the new name.
- **Breaking:** on Android 14 and later, `request()` while access is `limited` returns it without showing the photo picker, as on iOS. `presentLimitedPicker()` changes the selection.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `grant.photos.presentLimitedPicker()`: lets the user change the selected photos when access is `limited`.
- `grant.photosAdd`: permission to add photos without reading the library.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Photo library permission on iOS and Android, with `status()` and `request()`.
