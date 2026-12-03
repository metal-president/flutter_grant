## 0.4.0

- Requires grant 0.4.0.
- pub.dev: the description says what `ensure()` does, and the topics list only iOS.

## 0.3.3

- Requires grant 0.3.3.
- Docs: the README and the example start with `ensure()`, and the README shows the system dialog on iOS 27.2.

## 0.3.2

- `request()` takes the options of the tracking prompt of iOS 27.2 and later: `preferExpandedInterface` (the full-page sheet in the whole EU) and `additionalInformation` (an Additional Information button; a tap returns `notDetermined` with `PromptDialog.shown`). With either option, a denied status is asked again on iOS 27.2 and later, since the EU allows it a year after the answer; a denial that stays reports `PromptDialog.unknown`. Before iOS 27.2 the options use the usual prompt.
- `request()` now always passes `AppTrackingRequestOptions` to the backend, so `FakeGrant` records them instead of null for a plain request.
- `grant_setup.json` lists the optional `NSUserTrackingMarkdownUsageDescription` (iOS 27.2 and later, EU), which `grant_doctor` mentions; the README explains the EU prompt.

## 0.3.1

- Requires grant 0.3.1, which adds `ensure()` (explain, request and offer the settings in one call) and `RequestResult.needsSettings` and `isUsable`.
- `grant_setup.json`: the setup this package needs from the app, which `grant_doctor` checks (`dart run grant_doctor`). The README's "Getting started" is written from it.

## 0.3.0

- Android: the Java package moves from `com.ttechapp.grant_app_tracking` to `com.t_tech_app.grant_app_tracking`. Keep rules that name the old package need the new name.
- Requires grant 0.3.0.

## 0.2.0

- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: App tracking (App Tracking Transparency) permission on iOS, with `status()` and `request()`.
