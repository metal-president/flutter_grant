## 0.2.0

- `grant.bluetooth.requestServiceEnable()`: asks the user to turn Bluetooth on (Android system dialog, with the Bluetooth settings as fallback).
- `serviceStatusChanges` and `openServiceSettings()`.
- Requires grant 0.2.0, which adds `statusChanges` and `shouldShowRationale()` to every permission.

## 0.1.0

- First release: Bluetooth permission on iOS and Android, with `status()`, `request()` and `serviceStatus()`.
