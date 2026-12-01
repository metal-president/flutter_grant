# Releasing

Every release of the packages in this repository follows these steps.

1. **Security review ×3.** Three independent reviews of the changes since the
   last release (for example: a full read-through; supply chain, build files
   and published contents; runtime data flow and untrusted input). Look for
   malicious or unexpected code, secrets, and security weaknesses. Fix every
   finding before continuing.
2. **Accuracy review.** Check code, comments and documentation (README,
   CHANGELOG, `docs/`, dartdoc) for mistakes and outdated information,
   verified against the official Apple, Android and Flutter documentation.
   If a new OS or SDK has been released since the last release (iOS / Xcode,
   Android / API level, Flutter / Dart, FFIgen / JNIgen), review what changed
   and update code and docs for it (new or deprecated APIs, changed behavior,
   permission rules, version requirements).
3. **README review.** Read the README of each package as a new user would:
   - Is it clear what the package is for, what it can do and when to use it?
   - Can a new user follow the setup (Info.plist keys, Android manifest,
     dependencies, imports) and the first example without missing steps?
   - Is the text easy to read: short sentences, no repeated notes, details
     after the basics?

   CI compiles the Dart examples of every package README
   (`tool/check_readme_snippets.dart`); this review covers what it cannot.
4. **Linking check.** An app that depends on one permission package must not
   link the system APIs of the others: build the example with only that
   package and check the iOS binary's linked frameworks and the merged
   Android manifest's permissions.
5. **Minimum OS check.** Run the example on the oldest supported iOS
   simulator and Android emulator: status and request must work and nothing
   may crash.
6. **Pull request.** Bump versions (`pubspec.yaml`, the iOS podspec and
   `version` in `android/build.gradle.kts`; grant_doctor has only
   `pubspec.yaml`) and changelogs, open
   a PR and wait for all CI jobs (`analyze-test`, `analyze-test-lowest`,
   `android-lint`, `android-unit-test`, `build-android`, `build-web`, and
   `build-ios` and `build-ios-xcode-27` with Swift Package Manager and
   CocoaPods) to pass, then squash-merge. (For pull requests that change only `*.md` files and
   `docs/`, a `changes` job decides which jobs run, and only `analyze-test`
   (which always runs) does real work: the other jobs are skipped, and the required `build-ios` checks run
   on Linux with every step skipped so they still report.)
7. **Publish** from a clean, up-to-date `main`: `dart pub publish --dry-run`
   (0 warnings), then `dart pub publish`. Publish `grant` first, then
   `grant_location`, then the other packages once the versions they depend
   on are visible on pub.dev. `grant_doctor` depends on none of them.
8. **Tag** each published package: `<package>-vX.Y.Z`.
