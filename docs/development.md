# Development

## Requirements

- Flutter 3.50 or later. The repository pins the version in `.fvmrc`; with
  [FVM](https://fvm.app) run `fvm install` once and prefix commands with
  `fvm` (`fvm flutter ...`, `fvm dart ...`).
- Xcode for iOS builds, Android Studio (or the Android SDK) and Java 17 for
  Android builds.
<!-- repo-specific: requirements -->
<!-- /repo-specific -->

<!-- repo-specific: layout -->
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
- Packages declare no runtime permissions in their Android manifests: the
  app declares the ones it uses, and the backend asks for those. Normal
  permissions needed to read a state (such as `ACCESS_WIFI_STATE`) are fine.
- Web support is plain Dart (`package:web`); a package without it still
  builds for the web and reports `unsupported`.
- The pubspec `description` names the permission as the README's first
  line does, adds `(Android only)` or `(iOS only)` for a package of one OS,
  and says what `ensure()` does, in 60 to 180 characters (pub.dev's range).
  `topics` include `permissions` and the platforms the package supports.

## Inside a package

| Path | Contents |
| --- | --- |
| `lib/<package>.dart` | The library: re-exports `grant` and `src/permission.dart`. |
| `lib/src/permission.dart` | The permission class and the `grant.<name>` extension getter. |
| `lib/src/backend.dart` | Picks `backend_native.dart` (iOS, Android), `backend_web.dart` or `backend_stub.dart` with conditional exports. |
| `lib/src/backend_native.dart` | The iOS and Android backends. Device calls can be replaced by parameters, so the tests run them on the Dart VM. |
| `lib/src/native/*.g.dart` | Generated bindings; do not edit. |
| `ios/<package>/Sources/<package>/*Bridge.swift` | The Swift bridge. Results come back through a C function pointer (`NativeCallable.listener`), so no Objective-C block trampolines are needed. Change events are posted to a Dart port (`NativeApi.postCObject`), which a hot restart closes. |
| `ios/<package>/Sources/<package>/DartPost.swift`, `GrantRecord.swift`, `GrantEntitlements.swift` | Helpers copied into the packages that need them (each plugin is its own Swift module); keep the copies identical. |
| `android/src/main/java/.../*Bridge.java` | The Java bridge, for state that the shared code in `grant` cannot read. |
| `grant_setup.json` | What the app must add: Info.plist keys, Xcode capabilities and manifest entries, and which of them each permission needs. grant_doctor checks apps against it, and the README's "Getting started" and "Related packages" are generated from it. |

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
- `related`: other packages that apps often need with this one, each with
  `package` and `reason` (a sentence ending with a period), for the
  README's "Related packages" section before "Testing". Leave it out when
  there are none.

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
<!-- /repo-specific -->

## Checks

Run these before opening a pull request; CI runs the same ones.

<!-- repo-specific: checks -->
```bash
fvm dart format packages example tool
fvm flutter analyze packages example tool
fvm dart run tool/check_readme_snippets.dart && fvm flutter analyze build/readme_snippets
fvm dart run tool/generate_setup_docs.dart --check
```

Tests:

```bash
# Dart tests of a package (and of the example app)
(cd packages/<package> && fvm flutter test)
# grant_doctor is pure Dart
(cd packages/grant_doctor && fvm dart test)
# The web helpers of grant, and the web backends of the packages, in Chrome
(cd packages/grant && fvm flutter test --platform chrome test/web_test.dart)
(cd example && fvm flutter test --platform chrome test/web_test.dart)
# JVM tests (Robolectric) of the Java code
(cd example && fvm flutter build apk --config-only &&
  cd android && ./gradlew :grant:testDebugUnitTest :grant_location:testDebugUnitTest)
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
<!-- /repo-specific -->

<!-- shared: versions -->
## Versions

### Rules

- **Flutter and Dart.** The lowest supported Flutter and Dart versions are
  raised only when a needed feature or fix requires it. `.fvmrc` pins the
  Flutter version used for development and CI, and may move to the latest
  stable release at any time.
- **Flutter beta.** A weekly workflow, which can also be run by hand,
  runs the analysis, the tests, the check of the README code examples and
  the example builds for Android and iOS (with Swift Package Manager and
  with CocoaPods) on the latest Flutter beta, to find breaking changes
  before they reach a stable release. Pull request CI runs on the pinned
  stable version only.
- **Build values follow Flutter.** The values below are the defaults of the
  lowest supported Flutter and of its plugin template. They are reviewed
  together whenever the lowest supported Flutter is raised. There are two
  exceptions: the podspec's `swift_version`, and the JDK of the CI jobs that
  run Robolectric on new Android versions.
- **Android.**
  - `compileSdk` and `minSdk` are Flutter's defaults. Packages do not set
    `targetSdk`; the app does.
  - The Android Gradle Plugin of the packages, the examples and CI, and the
    Kotlin Gradle plugin of the packages that use Kotlin, are the plugin
    template's values. Dependabot does not update them.
  - The examples use the latest Gradle and the latest versions of their
    other plugins.
  - Every `gradle-wrapper.properties` sets `distributionSha256Sum` to the
    checksum Gradle publishes for the distribution, so the wrapper rejects
    any other download. Update it together with `distributionUrl`.
  - Java code compiles for Java 17, and CI uses JDK 17. Only the CI jobs
    that run Robolectric on new Android versions use JDK 21.
  - Every API above `minSdk` sits behind a `Build.VERSION.SDK_INT` check.
    Each package's Android lint checks `NewApi` with `abortOnError = true`,
    and CI runs it.
- **iOS.**
  - The minimum iOS version and the Swift version are Flutter's defaults.
    The podspec's `swift_version` matches the `swift-tools-version` of
    `Package.swift` (not the plugin template's `5.0`).
  - Each package ships a privacy manifest (`PrivacyInfo.xcprivacy`) in its
    sources, declared as a resource in `Package.swift` and bundled by the
    podspec.
  - Packages support both Swift Package Manager and CocoaPods. CI builds
    both, with the current Xcode (`macos-latest`) and with the next Xcode
    (a runner chosen by name).
- **Dependabot.** Packages and examples have separate Gradle entries. The
  package entry ignores the Android Gradle Plugin and the Kotlin Gradle
  plugin; the example entry ignores the Android Gradle Plugin. Every entry
  waits 7 days after a release (`cooldown`), so that a malicious release is
  likely to be found and removed first; security updates do not wait. The
  GitHub Actions entry also updates the actions in `.github/actions/`.
- **GitHub Actions.** Every action is pinned to a full-length commit SHA,
  which the repository settings require. Flutter is installed by
  `.github/actions/setup-flutter`, the same file in every repository: it
  checks the release archive against the SHA-256 and the SDK against the
  commit in Flutter's release list.
- **pub dependencies.**
  - Dependencies use caret ranges (`^`). The lower bound is the oldest
    version that has the needed features and no known bug or vulnerability
    that affects the package. When a fix for such a problem is released, the
    next release raises the lower bound.
  - Each release reviews the changelogs and security advisories of the
    dependencies ([releasing.md](releasing.md)).
  - CI runs analyze and the tests with the versions in `pubspec.lock`,
    which Dependabot updates every week, and again after
    `flutter pub downgrade`.
  - Pull request CI runs `flutter pub get --enforce-lockfile`, which fails
    when `pubspec.lock` does not match the pubspecs or a downloaded package
    does not match its content hash. Commit `pubspec.lock` with every
    change to a pubspec.
- **Where versions are written.** The policy and the values live in this
  document. The README states only the requirements users need: the lowest
  supported Flutter (for example "Flutter 3.50 or later") and the minimum
  OS versions.

### Current values

| Item | Value |
| --- | --- |
| Flutter (lowest supported) | 3.50.0 |
| Dart (lowest supported) | 3.14.0 |
| Android compileSdk | 36 |
| Android minSdk | 24 |
| Android Gradle Plugin | 9.3.1 |
| Kotlin (packages that use Kotlin) | 2.4.20 |
| Java (compilation and CI) | 17 |
| JDK of CI jobs that run Robolectric on new Android | 21 |
| iOS minimum | 15.0 |
| Swift (Package.swift and podspec) | 5.9 |
<!-- /shared -->

<!-- repo-specific: version-exceptions -->
### Exceptions in this repository

- No package uses Kotlin, so the Kotlin row does not apply.
- The Android unit tests (Robolectric) run on JDK 17; no CI job uses
  JDK 21.
<!-- /repo-specific -->

## Security

### Promises

What the packages protect, the places where that data is kept or passes
through, and the test, or the place in the code, that holds each promise.
A promise, in bold, is what every change is reviewed against. Its rows name
the places, failures, overlaps and restarts that are covered; the README of
the package tells the limits. Add a row with every change that adds a place
or a situation. This document is public:
report a weakness that is not fixed yet as `SECURITY.md` says, not here.

<!-- repo-specific: security-promises -->
The packages ask for permissions and report their status. They handle no
credentials. What they keep between launches is which permissions the app
has asked for and, for the local network on iOS, the last answer.

**The record of this holds nothing else, and is left out of backups.**

| Place and situation | Held by |
| --- | --- |
| Android: the file is in the no-backup directory | `GrantBridgeTest.java`: `theRecordIsKeptOutOfBackupsAndReadAgain` |
| Android: the file holds the names of permissions only | The code that writes it, in `GrantBridge.java` |
| iOS: the value is a number, and it is not written to a file when its directory cannot be excluded from backups | `GrantRecord.swift`: `set` takes an `Int`, and `file` returns no file unless the exclusion was set |

**The Android manifests of the packages declare no activity, service,
receiver or provider.** A receiver that a package registers while the app
runs only makes it read the status again. On iOS, a request for the local
network opens a listener while it runs, which cancels every connection
(`GrantLocalNetworkBridge.swift`).
<!-- /repo-specific -->

### Review

- Every pull request gets a security review by a reviewer who did not write
  the change. A change that touches a promise gets two.
- The review ends with the commit status `security-review` on the reviewed
  commit, which the `main` branch requires. It does not carry over to a new
  commit: review that one again.
- Any open finding, or anything that could not be checked, keeps the pull
  request from being merged. Documenting a weakness, leaving it for the next
  version or skipping its test does not close it.
- A fix comes with a test that fails without it.
- One pull request has one purpose and stays small enough to be read in
  full: split it when it changes more than about 1,000 lines besides tests
  and generated files.

## Pull requests and CI

- Work on a branch, open a pull request and squash-merge it once every CI
  job and the [security review](#review) pass. The squash commit takes the
  pull request's title and the messages of its commits, so write each
  commit message as it should read on main.
- Workflows run with read-only repository permissions (`contents: read`)
  and use no secrets. Pull requests from forks use the `pull_request`
  event, never `pull_request_target`. Workflows of first-time contributors
  wait for approval.
- Actions are pinned to a full commit SHA, with the version in a comment.
  Dependabot updates them.
- Pull requests that change only Markdown files and `docs/` skip the builds
  and tests that the change cannot affect; required checks still report.

<!-- repo-specific: ci -->
CI (`.github/workflows/ci.yaml`) runs these jobs on the stable Flutter in
`.fvmrc`: `analyze-test`, `analyze-test-lowest`, `android-unit-test`,
`android-lint`, `build-android`, `build-web`, and `build-ios` and
`build-ios-xcode-27`, each with Swift Package Manager and CocoaPods. For
pull requests that change only `*.md` files and `docs/`, a `changes` job
runs first; only `analyze-test` does real work, and the required `build-ios`
checks run on Linux with every step skipped so they still report. The weekly
workflow (`.github/workflows/weekly.yaml`) runs the analysis, the tests
(with the web tests), and the Android, iOS (Swift Package Manager and
CocoaPods) and web example builds on the latest Flutter beta.
<!-- /repo-specific -->

## History and commits

- Everything pushed is public and stays in the history, even after it is
  removed from a later commit. Check the diff and the commit message before
  every push.
- Never commit secrets (tokens, keys, passwords) or personal details (email
  addresses, local paths, user or machine names), including in scripts,
  sample output and logs.
- Commits use the GitHub `noreply` email address.
- `main` is changed only through pull requests; its history is never
  rewritten.

Releases follow [releasing.md](releasing.md).
