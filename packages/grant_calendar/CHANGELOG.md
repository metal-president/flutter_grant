## 0.4.0

- `ensure()` asks to raise write-only access (`limited`, iOS 17 and later) to full access, without calling `explain`, instead of returning `limited`. iOS shows that dialog only the first time the app asks for full access.
- Requires grant 0.4.0, for the change above.
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on iOS 27.2 and Android 17.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_calendar` to `com.t_tech_app.grant_calendar`. Keep rules that name the old package need the new name.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `grant.calendarWrite`: permission to add events without reading the calendar (iOS 17 write-only access).
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Calendar permission on iOS and Android, with `status()` and `request()`.
