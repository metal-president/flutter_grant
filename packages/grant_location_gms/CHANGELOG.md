## 0.4.1

- While location is on, `requestServiceEnable()` without `highAccuracy` returns `enabled` at once and shows nothing. Before, the dialog of Google Play services or the location settings could open.
- With `highAccuracy`, the result is `enabled` whenever location is on, also when the user declines the dialog. The README said `declined`.
- Without Google Play services, calls at the same time open the location settings once.
- A Flutter engine that ends in the background no longer ends the request with `notShown` while the dialog is open.
- In an app with several Flutter activities, the dialog opens from the activity in front. Before, the result was `notShown` once the activity on top had closed. When the app brought an earlier activity back to the front, the call did not end when the user answered.
- `FakeGrant` counts calls at the same time once, as on a device.
- Requires grant 0.4.3.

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
