## 0.2.0

- `grant.location.requestPrecise()`: asks for precise location when the user granted approximate location only (iOS temporary full accuracy with a purpose key; Android re-request).
- `serviceStatusChanges` and `openServiceSettings()` for location services.
- Android: `serviceStatus()` returns `notAvailable` on devices without location hardware.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Location permission on iOS, Android and the web, with `status()`, `request()` and `serviceStatus()`.
