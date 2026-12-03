## 0.4.0

- iOS: `status()` and `request()` read the app's entitlements first and throw `GrantConfigurationException` without the Communication Notifications capability, as the README says, instead of calling the framework without it.
- Requires grant 0.4.0.
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does, and the topics list only iOS.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on iOS 27.2.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_focus_status` to `com.t_tech_app.grant_focus_status`. Keep rules that name the old package need the new name.
- Requires grant 0.3.0.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Focus status permission on iOS, with `status()` and `request()`.
