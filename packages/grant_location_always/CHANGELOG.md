## 0.4.2

- Android 10 and later: once the user declines location, the status reads `denied`, as `grant.location` does, until location while in use is allowed. Before, it stayed `notDetermined`, so `ensure()` never offered the settings. A request asks for location again while Android still shows the dialog, and reports `needsSettings` once it no longer does, so `ensure()` then offers the settings.
- Android 10 and later: `shouldShowRationale()` is true while location is `denied`, also where Android suggests nothing, as after the user closed the dialog. So `ensure()` explains before every request that asks for location again, as Google Play asks of apps that use background location.
- Android 10 and later: `request()` checks that the manifest declares `ACCESS_BACKGROUND_LOCATION` before it asks for location. Before, it showed the location dialog first and threw `GrantConfigurationException` only once the user allowed location.
- Android 10 and later: without `ACCESS_FINE_LOCATION` or `ACCESS_COARSE_LOCATION` in the manifest, `status()`, `statusChanges` and `shouldShowRationale()` throw `GrantConfigurationException`, as `request()` does. Before, the status read `notDetermined`.
- Requires grant 0.4.2 and grant_location 0.4.2, which detect whether Android showed the dialog: with earlier versions, closing the location dialog a second time reported `needsSettings` although Android still asked.

## 0.4.1

- Setup: `ACCESS_FINE_LOCATION` alone is enough, as for grant_location, so the README and grant_doctor no longer ask for `ACCESS_COARSE_LOCATION`. Apps that declare both keep working.

## 0.4.0

- iOS: iOS asks about always access once, and a request is now recorded as that one question: from "while in use" whatever the answer (also on iOS 27, where the app cannot tell whether the dialog showed), and from `notDetermined` when "Allow While Using App" grants always access provisionally. From then on "while in use" reads as `denied`, and `request()` returns `notShown` (`needsSettings`) instead of asking again. Before, the status went back to `notDetermined`, so on iOS 27 `ensure()` explained and asked on every call.
- iOS: without a provisional grant, "while in use" from the first dialog still reads as `notDetermined`, and a later request asks about always access. A request while the app is in the background, where iOS shows no dialog, no longer counts as asking.
- Requires grant 0.4.0 and grant_location 0.4.0.
- Docs: the provisional grant (the settings show "While Using the App" meanwhile) and "Allow Once".
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says what `ensure()` does.

## 0.3.3

- iOS 27: the first request (from `notDetermined`) waits for the answer instead of returning `notDetermined` after 2 seconds with the dialog still on screen.
- iOS 27: a request from "while in use" cannot tell whether iOS shows the "allow always" dialog, which keeps the app active. After 2 seconds it returns `dialog` `PromptDialog.unknown`, and `statusChanges` reports the answer.
- iOS: after the location permission is reset in the settings, the next request asks about always access again.
- Requires grant 0.3.3 and grant_location 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on iOS 27.2 and Android 17.
- Docs: iOS 27.2 grants always access provisionally (`granted`) when the user chooses "while in use" for a first request.

## 0.3.1

- Requires grant 0.3.1 (which adds `ensure()`, to explain, request and offer the settings in one call, and `RequestResult.needsSettings` and `isUsable`) and grant_location 0.3.1.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_location_always` to `com.t_tech_app.grant_location_always`. Keep rules that name the old package need the new name.
- iOS: whether the app asked for always access is kept in a file that is left out of backups, instead of UserDefaults. A value restored on a new device made the status read `denied` there before the app asked.
- iOS: `statusChanges` and `serviceStatusChanges` survive a hot restart, with or without listening again.
- Requires grant 0.3.0. On Android, grant no longer restores its record of the permissions the app asked for from a backup: on a new device, permissions the app never asked there read as `notDetermined` again instead of `denied`.

## 0.2.0

- `serviceStatusChanges` and `openServiceSettings()`, shared with `grant.location`.
- iOS: `statusChanges` follows authorization changes from the system.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Location at all times (background location) permission on iOS and Android, with `status()`, `request()` and `serviceStatus()`.
