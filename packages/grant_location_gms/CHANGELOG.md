## 0.4.0

- Requires grant 0.4.0 and grant_location 0.4.0.
- Docs: the README links the packages that apps often use with this one, under "Related packages".
- pub.dev: the description says that this is an add-on for grant_location.

## 0.3.1

- Requires grant 0.3.1 (which adds `ensure()`, to explain, request and offer the settings in one call, and `RequestResult.needsSettings` and `isUsable`) and grant_location 0.3.1.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_location_gms` to `com.t_tech_app.grant_location_gms`. Keep rules that name the old package need the new name.
- **Breaking:** `ServiceEnableResult` moved to grant, and `playServicesUnavailable` is now `settingsOpened`, which Bluetooth returns too.
- **Breaking:** in tests, set the result with `fake.onRequestServiceEnable(grant.location, result)`; the call records `LocationServiceEnableOptions`.
- Uses Google Play services location 21.4.0.
- Requires grant 0.3.0.

## 0.2.0

- First release: `grant.location.requestServiceEnable()`, which asks the user to turn location services on with the Google Play services dialog on Android.
