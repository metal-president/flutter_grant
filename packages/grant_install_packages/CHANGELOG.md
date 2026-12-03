## 0.4.0

- Requires grant 0.4.0.
- Docs: the permission is called "Install unknown apps", as in the Android settings.
- pub.dev: the description says what `ensure()` does, and the topics list only Android.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on Android 17.

## 0.3.1

- Requires grant 0.3.1.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_install_packages` to `com.t_tech_app.grant_install_packages`. Keep rules that name the old package need the new name.
- Requires grant 0.3.0.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Installing packages (unknown app sources) permission on Android, with `status()` and `openSettings()`.
