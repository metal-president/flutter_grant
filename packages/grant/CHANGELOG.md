## 0.4.3

- **Behavior change:** a button in the dialog of `explain` must not wait for `ensure()` of the same permission. Such a call now waits for the call that shows the dialog, so neither ends. Close the dialog first: `ensure()` goes on by itself when `explain` returns true. For the same reason, `explain` and `openSettings` must always complete: until they do, later `ensure()` calls of the permission wait.
- A call made while the same one is in progress, such as after a double tap, asks once and returns the same result: `request()`, `ensure()`, `requestPrecise()`, `presentLimitedPicker()` and `requestServiceEnable()`. Before, a second dialog could follow, and Android stops asking after the second denial.
- `openSettings()`, `openServiceSettings()` and `openAppSettings()` open the screen once when called at the same time. On iOS, a second `openAppSettings()` waits until the user is back instead of returning false.
- `ensure()` reads the status again after `explain`, and does not ask when the permission became usable in the meantime.
- Android: in an app with several Flutter activities, the dialog opens from the activity in front. Before, once the activity on top closed, every request from the one below failed with "No foreground activity" and `shouldShowRationale()` was always false. When the app brought an earlier activity back to the front, `request()` did not end when the user answered.
- Android: when the activity that asked closes while the dialog is open and another Flutter activity is left, `request()` returns the status once the user has answered. Before, it threw a `GrantException`.
- `FakeGrant` counts calls at the same time once, as on a device: a call that shares the result of one in progress is not recorded.

## 0.4.2

- Android: `RequestResult.dialog` comes from what the request saw instead of an inference from the permission state. Android 17 and later do not start the permission screen when they will not ask, so a request that leaves a permission `denied` reports `dialog` exactly. Earlier versions start the screen for every request and close it on their own within a fraction of a second when they do not ask: a request reports `shown` when the screen stayed in front of the app for half a second or more, or when Android suggests an explanation before or after it. This fixes the three cases where the inference was wrong:
  - Closing the dialog without an answer (back, or a tap outside) a second time reports `shown`. Before, it reported `notShown`, so `needsSettings` was true although Android still asked.
  - Declining the upgrade to precise location reports `shown`.
  - A permission that Android grants without a dialog, with another permission of its group (for example `BLUETOOTH_CONNECT` after `BLUETOOTH_SCAN`), reports `notShown`. Before, it reported `shown`.

  The first request after a device restore of a permission that the user declined for good now reports `notShown`. On Android 16 and earlier, a user who answers within half a second can get `notShown`.
- Docs: the README replaces the limits of the inference and the planned change with the remaining limit. `PromptDialog.unknown` and `RequestResult.dialog` say the same.

## 0.4.1

- Android 12 and later: a request for precise location while approximate location is allowed (the upgrade to precise location) also asks for approximate location, as these versions want. Before, Android could ignore the request and show no dialog.
- Docs: the README lists the limits of the Android dialog inference, says that a later version is planned to detect whether the dialog actually appeared, and how to write apps that keep working unchanged then: decide on offering the settings with `needsSettings` or `ensure()`, and handle `unknown` when reading `dialog`. `PromptDialog.unknown` and `RequestResult.dialog` say the same.
- Docs: `ExplainReason.firstTime` and `ensure()` no longer say that the system dialog always follows the explanation, and the README lists when it may not ("When no dialog follows the explanation").

## 0.4.0

- `ensure()` asks to raise a `limited` status to full access where a request can do that, without calling `explain`, instead of returning it. Permission packages turn this on with the new protected getter `RequestablePermission.raisesLimited`; only grant_calendar does (write-only access on iOS 17 and later).
- Docs: `shouldShowRationale()` says that Android suggests an explanation from the app; Android shows nothing itself.
- Docs: the README has a "Choosing packages" table for features that need more than one package or none, and describes one-time permissions ("Allow Once" on iOS, "Only this time" on Android), which calls throw `GrantConfigurationException` for each kind of missing setup, the two cases where the Android dialog inference is wrong, what a device restore does to the request record, the cases of `PromptDialog.unknown` (app tracking with a prompt option, and the web), and when `serviceStatusChanges` reads the status again.
- pub.dev: the description says that there is one package per permission and what `ensure()` does.

## 0.3.3

- `SettingsPermission.ensure()`: the permissions that the user allows on a settings screen get one call too. It returns the status at once when the permission is usable, `restricted` or `unsupported`; otherwise it calls `explain` (the app's own explanation, which returns whether to go on), opens the settings screen and returns the status once the user is back.
- Docs: the README starts with `ensure()`, compares its flow with the same steps written out, and shows the system dialogs with the OS version they were taken on (iOS 27.2 and Android 17).
- Docs: on iOS 27, `PromptDialog.unknown` also comes from a request of grant_location_always from "while in use".

## 0.3.1

- `RequestResult.needsSettings`: the status is `denied` and the system showed no dialog, so only the settings can change it. `RequestResult.isUsable`: the same as `status.isUsable`.
- `ensure()` on every permission that can be requested: explains the permission (`ExplainReason.firstTime`, or `afterDenial` when Android suggests it), requests it, and offers the settings when only they can change it, with the app's own UI in two callbacks. Returns the final status.
- Android: the record of the permissions the app asked for is no longer replaced with an empty one when it cannot be read (for example before the first unlock); it is read again later. A request that fails to start no longer counts as asked.

## 0.3.0

- **Breaking:** `requestServiceEnable()` returns a `ServiceEnableResult` (moved here from grant_location_gms), with `settingsOpened` for "the settings screen opened instead of a dialog, and the feature is still off". `FakeGrant.onRequestServiceEnable` takes a `ServiceEnableResult`, and `PermissionBackend.callExtension` and `FakeGrant.onExtension` are removed: add-ons go through `requestServiceEnable` too.
- Android: the Java packages of every plugin move from `com.ttechapp` to `com.t_tech_app`, after the t-tech-app.com domain. Apps need no change (Flutter generates the plugin registration); keep rules that name the old packages need the new name.
- `SettingsScreenPermission`: every permission with `openSettings()`, including notifications, so code that handles any permission can open its settings screen.
- Android: the record of the permissions the app asked for is kept in a file that is left out of backups. A record restored on a new device made permissions that were never asked there read as `denied`.
- Android: `openServiceSettings()` returns false when the feature's settings screen cannot open, instead of opening the app's page.
- A hot restart no longer ends the app or leaves watchers running: the iOS watchers behind `statusChanges` and `serviceStatusChanges` post to a Dart port that a hot restart closes, and the watchers and Android broadcast receivers of the previous run stop the first time the app listens again.
- `statusChanges` and `serviceStatusChanges` emit the first value read after an error, even if it equals the one before.
- Web: cancelling a change stream before the browser answered no longer leaves a listener behind.
- Docs: the change streams need the Flutter binding (use them in the main isolate); `serviceStatus()` returns `unknown` rather than throwing when the platform cannot tell; the iOS dialogs that can show more than once.
- `package:grant/grant_native.dart` (for the permission packages, not apps): `iosEvents` takes the engine, a Dart port and `stopEngine`; `AndroidPermissions.startForResult` returns null when the activity went away; `AndroidPermissions.openSettings` takes `fallBackToApp`; `FakeAndroidPlatform.canStartForResult`.

## 0.2.0

- `Permission.statusChanges`: a stream of status changes, re-read when the app returns to the foreground and when the system reports a change.
- `Permission.shouldShowRationale()`: whether Android suggests explaining the permission before asking again (`false` elsewhere).
- `ServiceStatusPermission.serviceStatusChanges` and `openServiceSettings()`.
- Fakes: `FakeGrant.emitStatus`, `emitServiceStatus`, `setShouldShowRationale`, `onOpenServiceSettings`, `onRequestServiceEnable`, `onRequestMore` and `onExtension`.
- iOS: a request reports `PromptDialog.notShown` when the status is still `notDetermined` afterwards.

## 0.1.0

- First release: the shared types of the grant packages (`PermissionStatus`,
  `RequestResult` with `PromptDialog`, `ServiceStatus`), `grant.openAppSettings()`,
  and fakes for app tests (`package:grant/testing.dart`).
