# grant_doctor

Checks that a Flutter app is set up for the
[grant](https://pub.dev/packages/grant) permission packages it uses: the
Info.plist usage descriptions, the AndroidManifest permissions and the Xcode
capabilities. It prints what is missing with the lines to add, so the app
does not have to run (and throw `GrantConfigurationException`) to find out.

> **Status:** 0.x. Breaking changes come with a new minor version.

## Usage

Add it as a dev dependency, so it is not part of the app:

```bash
flutter pub add dev:grant_doctor
```

Run it from the app's directory (after `flutter pub get`):

```bash
dart run grant_doctor
```

```text
Checked grant_camera, grant_location.

iOS (ios/Runner/Info.plist)
  i deployment target: iOS 15 (grant's minimum); keys needed only by older versions are not checked.
  ✓ grant.camera: set up
  ✗ grant.location: add NSLocationWhenInUseUsageDescription:
      <key>NSLocationWhenInUseUsageDescription</key>
      <string>Explain why the app needs it.</string>
  i grant_location: optional NSLocationTemporaryUsageDescriptionDictionary: Needed for requestPrecise() on iOS: a dictionary whose keys are the purpose keys.

Android (android/app/src/main/AndroidManifest.xml)
  i minSdk: API 24 (grant's minimum); entries needed only by older versions are not checked.
  ✓ grant.camera: set up
  ✓ grant.location: set up

1 problem found.
```

It exits with 1 when something is missing, so it can run in CI:

| Exit code | Meaning |
| --- | --- |
| 0 | The app is set up. |
| 1 | Something the app needs is missing. |
| 2 | The app could not be read (for example before `flutter pub get`). |
| 64 | A wrong argument. |

Options: `-d`, `--directory <path>` (or `--directory=<path>`) checks the
app in another directory; `-h`, `--help` shows the usage.

## What it checks

- **Packages:** the grant packages that the app depends on, directly or
  through other packages (dev dependencies are left out). Each permission
  package describes its setup in a `grant_setup.json` file.
- **Permissions:** for a package with several permissions, such as
  `grant.photos` and `grant.photosAdd`, the ones the app's `lib/` code
  names (as `grant.photosAdd`). If it names none of them, the package's main
  permission. The others are listed as skipped.
- **iOS:** the keys in `ios/Runner/Info.plist` (an empty usage description
  or array counts as missing), and the capabilities as entitlements in the
  entitlements file (`CODE_SIGN_ENTITLEMENTS`) of every build configuration
  of the Runner target. Other targets, such as extensions, are not read.
- **Android:** the `<uses-permission>` entries of
  `android/app/src/main/AndroidManifest.xml` and of the Android plugins the
  app depends on (Android merges them), leaving out those the app removes
  with `tools:node="remove"`. Where any one of several entries is enough
  (such as fine or coarse location), one is enough here too. An entry whose
  `android:maxSdkVersion` stops below the versions grant asks on counts as
  missing. Manifests of other source sets (such as flavors) and of native
  libraries are not read; the report names the source sets.
- **OS versions:** settings that only older versions need are skipped when
  the app does not support them: the Android `minSdk` from
  `android/app/build.gradle(.kts)`, and the lowest
  `IPHONEOS_DEPLOYMENT_TARGET` of the Runner target (or of the project,
  where the target sets none). `flutter.minSdkVersion` and
  `flutter.targetSdkVersion` are read from the Flutter SDK the app uses. A
  value it cannot read counts as grant's minimum (Android API 24, iOS 15),
  and the report says which versions it used. A permission
  that only apps targeting a newer Android version need (such as
  `ACCESS_LOCAL_NETWORK` from API 37) is checked against the app's
  `targetSdk`; if it cannot be read, the report adds a note instead.
- **Optional entries:** entries a package can use but does not need (such
  as selected-photos access on Android) are listed as `i` notes.
- **Package versions:** the grant packages carry their setup data from
  0.3.1. Older ones are named in the report as not checked.

It does not change any file.

## License

MIT
