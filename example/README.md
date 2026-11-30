# grant_example

Example app of the grant permission packages. CI builds it for Android and
iOS (Swift Package Manager and CocoaPods).

Each row shows one permission: its status and, where the feature can be off
on its own (location, Bluetooth), whether it is on, both kept current with
`statusChanges` and `serviceStatusChanges`. The button asks for the
permission (or opens its settings screen). The menu next to it runs the
permission's other calls: `requestPrecise` and `requestServiceEnable` (from
`grant_location_gms`) for location, `requestServiceEnable` for Bluetooth,
`presentLimitedPicker` for photos, `openSettings` for notifications,
`openServiceSettings`, and `shouldShowRationale`.
