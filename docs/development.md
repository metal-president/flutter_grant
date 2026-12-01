# Development

## Requirements

- Flutter 3.50 or later. The repository pins the version in `.fvmrc`; with
  [FVM](https://fvm.app) run `fvm install` once and prefix commands with
  `fvm` (`fvm flutter ...`, `fvm dart ...`).
- Xcode for iOS builds, Android Studio (or the Android SDK) and Java 17 for
  Android builds.

## Layout

| Path | Contents |
| --- | --- |
| `packages/grant` | Core: shared types and opening the app's settings. Every permission package depends on it and re-exports it. |
| `packages/grant_<permission>` | One package per permission. |
| `packages/grant_doctor` | Command-line check of an app's setup, run as a dev dependency. Pure Dart, no Flutter. |
| `example` | App that lists every permission with its status and runs its calls; CI builds it for Android, iOS and the web. |
| `tool` | Repository scripts. |
| `docs` | Development and release notes. |

The repository is a [Dart pub workspace](https://dart.dev/tools/pub/workspaces):
one `flutter pub get` at the root resolves every package.

```bash
fvm flutter pub get
```

## Package rules

- One package per permission, so an app links only the permission APIs it
  uses. A package must not reference another permission's system APIs (iOS
  frameworks or Android permissions).
- Shared types live in `grant` and are re-exported by each permission
  package (`export 'package:grant/grant.dart';`). Apps import one package
  per permission and never need `grant` directly.
- No platform channels: iOS code is called through the Objective-C runtime
  with FFI (`package:objective_c`, FFIgen), Android code through JNI
  (`package:jni`, JNIgen). Each plugin's registration class only keeps the
  native code linked and provides what the bridge needs.
- Native code: Swift on iOS (Swift Package Manager and CocoaPods), Java on
  Android (JNIgen reads the Java sources).
- Minimums: Flutter 3.50, iOS 15.0, Android minSdk 24.
- Packages declare no runtime permissions in their Android manifests: the
  app declares the ones it uses, and the backend asks for those. Normal
  permissions needed to read a state (such as `ACCESS_WIFI_STATE`) are fine.
- Web support is plain Dart (`package:web`); a package without it still
  builds for the web and reports `unsupported`.

## Inside a package

| Path | Contents |
| --- | --- |
| `lib/<package>.dart` | The library: re-exports `grant` and `src/permission.dart`. |
| `lib/src/permission.dart` | The permission class and the `grant.<name>` extension getter. |
| `lib/src/backend.dart` | Picks `backend_native.dart` (iOS, Android), `backend_web.dart` or `backend_stub.dart` with conditional exports. |
| `lib/src/backend_native.dart` | The iOS and Android backends. Device calls can be replaced by parameters, so the tests run them on the Dart VM. |
| `lib/src/native/*.g.dart` | Generated bindings; do not edit. |
| `ios/<package>/Sources/<package>/*Bridge.swift` | The Swift bridge. Results come back through a C function pointer (`NativeCallable.listener`), so no Objective-C block trampolines are needed. Change events are posted to a Dart port (`NativeApi.postCObject`), which a hot restart closes. |
| `ios/<package>/Sources/<package>/DartPost.swift`, `GrantRecord.swift` | Helpers copied into the packages that need them (each plugin is its own Swift module); keep the copies identical. |
| `android/src/main/java/.../*Bridge.java` | The Java bridge, for state that the shared code in `grant` cannot read. |
| `grant_setup.json` | What the app must add: Info.plist keys, Xcode capabilities and manifest entries, and which of them each permission needs. grant_doctor checks apps against it, and the README's "Getting started" is generated from it. |

`grant` holds what the packages share: the runtime permission requests on
Android (`GrantBridge`), the iOS request flow, the wait for the user to come
back from a settings screen, and the web helpers. Packages use them through
`package:grant/grant_platform.dart`, `grant_native.dart` and `grant_web.dart`.

## Setup data

Each permission package lists its setup in `grant_setup.json`:

- `platforms`: the platforms the README covers (`ios`, `android`, `web`).
- `ios.infoPlist` and `android.manifest`: every key and entry the app may
  add, in README order. `readme: false` leaves one out of the README (such
  as alternatives); `note` says when an optional one is needed.
- `ios.capabilities`: Xcode capabilities, by name and entitlement.
- `permissions`: one per getter on `grant` (the main one first). Each
  `require` group needs at least one of its entries; an entry in no group
  is optional. A group is a list, or an object with `anyOf` and the OS
  versions that need it, `from` and `to` (Android API levels, iOS major
  versions), such as `{"anyOf": ["android.permission.READ_EXTERNAL_STORAGE"], "to": 32}`,
  and for Android `targetSdk` when only apps that target that API level or
  later need it, and `toFromTargetSdk` when `to` holds only for apps that
  target that API level or later. The manifest entry repeats them
  (`targetSdk`, `maxSdkFromTargetSdk`), and the README gets a comment for
  each.
  A manifest name that ends with `*` matches any permission with that
  prefix.

After changing it, regenerate the READMEs. The same command checks that the
data names every Info.plist key and Android permission the package's code
uses, and nothing else:

```bash
fvm dart run tool/generate_setup_docs.dart
```

## Bindings

After changing a Swift or Java bridge, regenerate the bindings (needs Xcode
and the Android SDK):

```bash
cd example && fvm flutter build apk --config-only && cd ..
fvm dart run tool/generate_bindings.dart [package ...]
```

## Checks

Run these before opening a pull request; CI runs the same ones.

```bash
fvm dart format packages example tool
fvm flutter analyze packages example tool
fvm dart run tool/check_readme_snippets.dart && fvm flutter analyze build/readme_snippets
fvm dart run tool/generate_setup_docs.dart --check
```

Tests:

```bash
# Dart tests of a package (and of the example app)
cd packages/<package> && fvm flutter test
# grant_doctor is pure Dart
cd packages/grant_doctor && fvm dart test
# The web helpers of grant, in Chrome
cd packages/grant && fvm flutter test --platform chrome test/web_test.dart
# JVM tests (Robolectric) of the Java code
cd example && fvm flutter build apk --config-only && cd android
./gradlew :grant:testDebugUnitTest :grant_location:testDebugUnitTest
```

The example has an integration test that reads every status through the
real native code (no dialogs). Run it on a simulator or emulator:

```bash
cd example && fvm flutter test integration_test -d <device>
```

Android lint (every API above minSdk behind a version check):

```bash
cd example && fvm flutter build apk --config-only && cd android
./gradlew :grant:lintDebug :grant_camera:lintDebug
```

Example builds:

```bash
cd example
fvm flutter build apk --debug
fvm flutter build ios --simulator --debug
fvm flutter build web
```

## Workflow

Work on a branch, open a pull request and squash-merge it once CI passes.
Releases follow [releasing.md](releasing.md).
