import 'dart:convert';
import 'dart:io';

import 'setup.dart';

/// Thrown when the app cannot be checked, for example before `pub get`.
final class DoctorException implements Exception {
  /// Creates the exception.
  const DoctorException(this.message);

  /// What went wrong.
  final String message;

  @override
  String toString() => message;
}

/// The oldest OS version that grant supports: Android API level and iOS
/// major version.
const grantMinSdk = 24;

/// The oldest iOS major version that grant supports.
const grantMinIos = 15;

/// An OS version read from the app, and where it came from.
typedef VersionSource = ({int version, String source});

/// The entitlements file of one build configuration of the Runner target:
/// [path] is relative to ios/ (null when the configuration sets none), and
/// [readable] is false when the configuration could not be read.
typedef EntitlementsSource = ({String? path, bool readable});

/// The parts of a Flutter app that grant_doctor reads.
final class AppProject {
  AppProject._(this.directory, this.name);

  /// Opens the app in [directory]. Throws [DoctorException] if it has no
  /// pubspec.yaml.
  factory AppProject.open(Directory directory) {
    final pubspec = File('${directory.path}/pubspec.yaml');
    if (!pubspec.existsSync()) {
      throw DoctorException(
        'No pubspec.yaml in ${directory.path}. Run grant_doctor in the '
        "app's directory, or pass it with --directory.",
      );
    }
    final name = RegExp(
      r'''^name:\s*['"]?([A-Za-z0-9_]+)''',
      multiLine: true,
    ).firstMatch(_read(pubspec))?.group(1);
    if (name == null) {
      throw DoctorException('No name in ${pubspec.path}.');
    }
    return AppProject._(directory, name);
  }

  /// The app's directory.
  final Directory directory;

  /// The app's package name.
  final String name;

  String _path(String relative) => '${directory.path}/$relative';

  late final _resolved = _resolve();

  /// The root directories of the packages the app depends on, directly or
  /// not (not counting dev dependencies), by name.
  ({Map<String, Uri> packages, Set<String> used, bool exact}) _resolve() {
    final config = _findPackageConfig();
    try {
      final packages = <String, Uri>{
        for (final p in _list(_readJson(config)['packages']))
          (p as Map<String, Object?>)['name']! as String: config.uri.resolve(
            _directoryUri(p['rootUri']! as String),
          ),
      };
      if (!packages.containsKey(name)) {
        throw DoctorException(
          '${config.path} does not list $name. Run `flutter pub get` in '
          '${directory.path} first.',
        );
      }
      final closure = _dependencyClosure(config);
      return (
        packages: packages,
        used: closure ?? packages.keys.toSet(),
        exact: closure != null,
      );
    } on TypeError {
      throw DoctorException('Could not read ${config.path}.');
    } on FormatException {
      throw DoctorException('Could not read ${config.path}.');
    } on UnsupportedError {
      throw DoctorException('Could not read ${config.path}.');
    }
  }

  /// The setups of the grant packages the app depends on, sorted by package
  /// name.
  List<PackageSetup> packageSetups() {
    final (:packages, :used, exact: _) = _resolved;
    final setups = <PackageSetup>[];
    for (final name in used.toList()..sort()) {
      final root = packages[name];
      if (root == null) continue;
      final file = File.fromUri(root.resolve('grant_setup.json'));
      if (!file.existsSync()) continue;
      try {
        setups.add(PackageSetup.parse(name, _read(file)));
      } on FormatException catch (e) {
        throw DoctorException('Could not read ${file.path}: ${e.message}');
      } on TypeError {
        throw DoctorException('Could not read ${file.path}.');
      }
    }
    return setups;
  }

  /// The grant packages the app uses at a version older than 0.3.1, which
  /// has no setup data to check, as `name version`.
  List<String> outdatedPackages() {
    final (:packages, :used, exact: _) = _resolved;
    final outdated = <String>[];
    for (final name in used.toList()..sort()) {
      final root = packages[name];
      if (root == null || !name.startsWith('grant_')) continue;
      if (File.fromUri(root.resolve('grant_setup.json')).existsSync()) continue;
      final version = _version(File.fromUri(root.resolve('pubspec.yaml')));
      if (version != null && _before031(version)) {
        outdated.add('$name $version');
      }
    }
    return outdated;
  }

  /// The manifests of the Android plugins the app depends on, by package
  /// name. Their permissions are merged into the app's manifest. Empty when
  /// the dependencies are not known exactly (no package_graph.json), since
  /// dev dependencies are not merged.
  Map<String, String> pluginManifests() {
    final (:packages, :used, :exact) = _resolved;
    if (!exact) return const {};
    return {
      for (final name in used.toList()..sort())
        if (name != this.name && packages[name] != null)
          if (File.fromUri(
                packages[name]!.resolve('android/src/main/AndroidManifest.xml'),
              )
              case final file when file.existsSync())
            name: _read(file),
    };
  }

  File _findPackageConfig() {
    var dir = directory.absolute;
    while (true) {
      final file = File('${dir.path}/.dart_tool/package_config.json');
      if (file.existsSync()) return file;
      final parent = dir.parent;
      if (parent.path == dir.path) {
        throw const DoctorException(
          'No .dart_tool/package_config.json found. Run `flutter pub get` '
          'first.',
        );
      }
      dir = parent;
    }
  }

  /// The packages the app depends on (not counting dev dependencies), from
  /// package_graph.json next to [config]; null if there is none (older pub
  /// versions), in which case every package is checked.
  Set<String>? _dependencyClosure(File config) {
    final graph = File('${config.parent.path}/package_graph.json');
    if (!graph.existsSync()) return null;
    final Map<String, List<String>> deps;
    try {
      deps = {
        for (final p in _list(_readJson(graph)['packages']))
          (p as Map<String, Object?>)['name']! as String: [
            for (final d in _list(p['dependencies'])) d! as String,
          ],
      };
    } on TypeError {
      throw DoctorException('Could not read ${graph.path}.');
    }
    if (!deps.containsKey(name)) {
      throw DoctorException(
        '${graph.path} does not list $name. Run `flutter pub get` in '
        '${directory.path} first.',
      );
    }
    final seen = <String>{};
    final queue = [name];
    while (queue.isNotEmpty) {
      final next = queue.removeLast();
      if (seen.add(next)) queue.addAll(deps[next] ?? const []);
    }
    return seen;
  }

  /// A setting of the app module's build file (such as `minSdk`): its
  /// value when it is a number or a Flutter default that can be read, and
  /// how it was found. Null when the build file does not set it.
  ({int? value, String source})? _gradleSetting(String name) {
    for (final file in const [
      'android/app/build.gradle.kts',
      'android/app/build.gradle',
    ]) {
      final f = File(_path(file));
      if (!f.existsSync()) continue;
      // Comments out, strings kept (a string can hold "/*" or "//").
      final code = _read(f).replaceAllMapped(
        RegExp(
          r'"(?:[^"\\\n]|\\.)*"|'
          r"'(?:[^'\\\n]|\\.)*'|/\*.*?\*/|//[^\n]*",
          dotAll: true,
        ),
        (m) => m.group(0)!.startsWith('/') ? '' : m.group(0)!,
      );
      // The defaultConfig block, if there is one (lint and testOptions
      // have a targetSdk of their own).
      final start = RegExp(r'\bdefaultConfig\s*\{').firstMatch(code);
      final block = start == null ? code : _block(code, start.end);
      final match = RegExp(
        '^[ \\t]*$name(?:Version)?[ \\t]*(=|\\(|[ \\t])[ \\t]*(.+?)[ \\t]*\$',
        multiLine: true,
      ).firstMatch(block);
      if (match == null) return null;
      // An expression, such as maxOf(flutter.minSdkVersion, 29), is kept
      // whole so that the report shows it.
      var raw = match.group(2)!;
      if (match.group(1) == '(' && raw.endsWith(')')) {
        raw = raw.substring(0, raw.length - 1).trim();
      }
      if (int.tryParse(raw) case final value?) {
        return (value: value, source: file);
      }
      if (_gradleValue(raw) case final value?) {
        return (value: value, source: '$file: $raw');
      }
      return (value: null, source: '$file sets $raw');
    }
    return null;
  }

  /// The value of a number, of `flutter.minSdkVersion` and the like (the
  /// defaults of the Flutter SDK that the app uses), or of `maxOf(...)` /
  /// `max(...)` of those. Null for anything else.
  int? _gradleValue(String raw) {
    final text = raw.trim();
    if (int.tryParse(text) case final value?) return value;
    if (RegExp(r'^flutter\.(\w+)$').firstMatch(text)?.group(1)
        case final property?) {
      return _flutterDefault(property);
    }
    final call = RegExp(r'^(?:maxOf|max|Math\.max)\s*\((.*)\)$')
        .firstMatch(text);
    if (call == null) return null;
    final args = call.group(1)!.split(',');
    if (args.length < 2) return null;
    int? best;
    for (final arg in args) {
      final value = _gradleValue(arg);
      if (value == null) return null;
      if (best == null || value > best) best = value;
    }
    return best;
  }

  /// A default of the Flutter SDK's Gradle plugin, such as
  /// `targetSdkVersion`, read from the SDK the app resolves to.
  int? _flutterDefault(String property) {
    final flutter = _resolved.packages['flutter'];
    if (flutter == null) return null;
    final file = File.fromUri(
      flutter.resolve(
        '../flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt',
      ),
    );
    if (!file.existsSync()) return null;
    final match = RegExp('val\\s+$property\\s*:\\s*Int\\s*=\\s*(\\d+)')
        .firstMatch(_read(file));
    return match == null ? null : int.parse(match.group(1)!);
  }

  /// The app's Android minSdk, at least [grantMinSdk].
  VersionSource get androidMinSdk {
    final setting = _gradleSetting('minSdk');
    return switch (setting) {
      null => (version: grantMinSdk, source: "grant's minimum"),
      (value: null, :final source) => (
        version: grantMinSdk,
        source: '$source, read as grant\'s minimum',
      ),
      (value: final v?, :final source) when v < grantMinSdk => (
        version: grantMinSdk,
        source: '$source: $v, below grant\'s minimum',
      ),
      (value: final v?, :final source) => (version: v, source: source),
    };
  }

  /// The app's Android targetSdk, or null when it cannot be read.
  int? get androidTargetSdk => _gradleSetting('targetSdk')?.value;

  /// The app's iOS deployment target (major version), at least
  /// [grantMinIos]: the lowest IPHONEOS_DEPLOYMENT_TARGET of the Runner
  /// target's build configurations, each falling back to the project's
  /// configuration of the same name.
  VersionSource get iosDeploymentTarget {
    final project = File(_path('ios/Runner.xcodeproj/project.pbxproj'));
    if (!project.existsSync()) {
      return (version: grantMinIos, source: "grant's minimum");
    }
    final text = _read(project);
    int? valueOf(String? body) {
      final m = RegExp(r'IPHONEOS_DEPLOYMENT_TARGET\s*=\s*"?(\d+)')
          .firstMatch(body ?? '');
      return m == null ? null : int.parse(m.group(1)!);
    }

    final projectValues = {
      for (final (:name, :body) in _configurations(text, 'PBXProject "Runner"'))
        name: valueOf(body),
    };
    final versions = [
      for (final (:name, :body) in _configurations(
        text,
        'PBXNativeTarget "Runner"',
      ))
        ?(valueOf(body) ?? projectValues[name]),
    ];
    if (versions.isEmpty) {
      return (version: grantMinIos, source: "grant's minimum");
    }
    final lowest = versions.reduce((a, b) => a < b ? a : b);
    return lowest < grantMinIos
        ? (
            version: grantMinIos,
            source: 'the Runner target sets $lowest, below grant\'s minimum',
          )
        : (version: lowest, source: 'the Runner target');
  }

  /// The build configurations of [owner] (such as `PBXNativeTarget
  /// "Runner"`): their names and build settings (null when they cannot be
  /// read).
  static List<({String name, String? body})> _configurations(
    String project,
    String owner,
  ) {
    final list = RegExp(
      '/\\* Build configuration list for ${RegExp.escape(owner)} \\*/\\s*=\\s*\\{'
      r'[^}]*?buildConfigurations\s*=\s*\(([^)]*)\)',
    ).firstMatch(project);
    if (list == null) return const [];
    return [
      for (final config in RegExp(
        r'([0-9A-Fa-f]{24})\s*/\* ([^*]+?) \*/',
      ).allMatches(list.group(1)!))
        (
          name: config.group(2)!,
          // The configuration's build settings end at its first "};".
          body: RegExp(
            '\\b${config.group(1)}\\s*/\\* [^*]+ \\*/\\s*=\\s*\\{(.*?)\\};',
            dotAll: true,
          ).firstMatch(project)?.group(1),
        ),
    ];
  }

  /// The Info.plist of the Runner target, or null if the app has no iOS
  /// project.
  File? get infoPlist {
    if (!Directory(_path('ios')).existsSync()) return null;
    return File(_path('ios/Runner/Info.plist'));
  }

  /// The entitlements file of each build configuration of the Runner target
  /// (CODE_SIGN_ENTITLEMENTS), by configuration name. Empty if the Xcode
  /// project or its Runner target cannot be read.
  Map<String, EntitlementsSource> get runnerEntitlements {
    final project = File(_path('ios/Runner.xcodeproj/project.pbxproj'));
    if (!project.existsSync()) return const {};
    return {
      for (final (:name, :body) in _configurations(
        _read(project),
        'PBXNativeTarget "Runner"',
      ))
        name: body == null
            ? (path: null, readable: false)
            : (
                path:
                    RegExp(
                          r'"?CODE_SIGN_ENTITLEMENTS(?:\[[^\]]*\])?"?\s*=\s*"?([^";]+)"?\s*;',
                        )
                        .firstMatch(body)
                        ?.group(1)
                        ?.trim()
                        .replaceFirst(
                          RegExp(
                            r'^(\$\(SRCROOT\)|\$\{SRCROOT\}|\$\(PROJECT_DIR\)|\$\{PROJECT_DIR\})/',
                          ),
                          '',
                        ),
                readable: true,
              ),
    };
  }

  /// Reads a file given relative to ios/, or null if it does not exist.
  String? readIosFile(String relative) {
    final file = File(_path('ios/$relative'));
    return file.existsSync() ? _read(file) : null;
  }

  /// The main AndroidManifest.xml of the app module, or null if the app has
  /// no Android project.
  File? get androidManifest {
    if (!Directory(_path('android')).existsSync()) return null;
    return File(_path('android/app/src/main/AndroidManifest.xml'));
  }

  /// The source sets other than main, debug and profile that have a
  /// manifest of their own, such as flavors.
  List<String> get otherManifests {
    final src = Directory(_path('android/app/src'));
    if (!src.existsSync()) return const [];
    return [
      for (final dir in src.listSync().whereType<Directory>())
        if (!const {'main', 'debug', 'profile'}.contains(_baseName(dir)) &&
            File('${dir.path}/AndroidManifest.xml').existsSync())
          _baseName(dir),
    ]..sort();
  }

  /// The Dart code of the app's lib/ directory.
  String get libSource {
    final lib = Directory(_path('lib'));
    if (!lib.existsSync()) return '';
    final buffer = StringBuffer();
    for (final file in lib.listSync(recursive: true).whereType<File>()) {
      if (file.path.endsWith('.dart')) buffer.writeln(_read(file));
    }
    return buffer.toString();
  }
}

/// The text from [start] up to the brace that closes the block opened just
/// before it.
String _block(String code, int start) {
  var depth = 1;
  for (var i = start; i < code.length; i++) {
    if (code[i] == '{') depth++;
    if (code[i] == '}' && --depth == 0) return code.substring(start, i);
  }
  return code.substring(start);
}

/// Reads [file] as text; throws [DoctorException] if it cannot.
String readText(File file) => _read(file);

String _read(File file) {
  try {
    return file.readAsStringSync();
  } on FileSystemException catch (e) {
    throw DoctorException('Could not read ${file.path}: ${e.message}');
  }
}

String _baseName(FileSystemEntity entity) =>
    entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);

String _directoryUri(String uri) => uri.endsWith('/') ? uri : '$uri/';

Map<String, Object?> _readJson(File file) {
  try {
    return jsonDecode(_read(file)) as Map<String, Object?>;
  } on FormatException catch (e) {
    throw DoctorException('Could not read ${file.path}: ${e.message}');
  } on TypeError {
    throw DoctorException('Could not read ${file.path}.');
  }
}

List<Object?> _list(Object? value) => (value as List<Object?>?) ?? const [];

/// The `version` in [pubspec], or null.
String? _version(File pubspec) {
  if (!pubspec.existsSync()) return null;
  return RegExp(
    r'''^version:[ \t]*["']?(\d{1,9}\.\d{1,9}\.\d{1,9})''',
    multiLine: true,
  ).firstMatch(_read(pubspec))?.group(1);
}

/// Whether [version] (`x.y.z`) is below 0.3.1, the first grant packages
/// with setup data.
bool _before031(String version) {
  final [major, minor, patch] = [
    for (final part in version.split('.')) int.parse(part),
  ];
  return major == 0 && (minor < 3 || (minor == 3 && patch < 1));
}
