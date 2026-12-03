## 0.4.0

- Requires grant 0.4.0.
- Docs: `status()` also throws `GrantConfigurationException` without the Siri capability.
- pub.dev: the description says what `ensure()` does, and the topics list only iOS.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_siri` to `com.t_tech_app.grant_siri`. Keep rules that name the old package need the new name.
- Requires grant 0.3.0.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Siri permission on iOS, with `status()` and `request()`.
