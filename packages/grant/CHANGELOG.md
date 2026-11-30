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
