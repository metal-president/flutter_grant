// Writes the "Getting started" and "Related packages" sections of each
// package README from the package's grant_setup.json (the data grant_doctor
// checks apps against), and checks that the data lists every Info.plist key
// and Android permission that the package's code uses.
//
// Usage, from the repository root:
//
//   dart run tool/generate_setup_docs.dart          # update the READMEs
//   dart run tool/generate_setup_docs.dart --check  # fail if out of date
//
// Packages without grant_setup.json (grant, grant_doctor, add-ons such as
// grant_location_gms) keep their README as written.
import 'dart:convert';
import 'dart:io';

import '../packages/grant_doctor/lib/grant_doctor.dart';

const _start = '## Getting started\n\n';
const _end = '\n## Usage\n';
const _related = '\n## Related packages\n';
const _testing = '\n## Testing\n';

void main(List<String> args) {
  final check = args.contains('--check');
  final problems = <String>[];
  final dirs = Directory('packages').listSync().whereType<Directory>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final dir in dirs) {
    final setupFile = File('${dir.path}/grant_setup.json');
    if (!setupFile.existsSync()) continue;
    final package = dir.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    final json = setupFile.readAsStringSync();
    final setup = PackageSetup.parse(package, json);
    final data = jsonDecode(json) as Map<String, Object?>;
    final platforms = (data['platforms'] as List?)?.cast<String>();
    if (platforms == null) {
      problems.add('${setupFile.path}: no "platforms".');
      continue;
    }
    problems.addAll(_checkData(dir, setup));
    final related = _relatedPackages(package, data['related'], problems);

    final readme = File('${dir.path}/README.md');
    final text = readme.readAsStringSync();
    final start = text.indexOf(_start);
    final end = start < 0 ? -1 : text.indexOf(_end, start);
    if (end < 0) {
      problems.add('${readme.path}: no "Getting started" before "Usage".');
      continue;
    }
    final withSetup =
        text.substring(0, start + _start.length) +
        _gettingStarted(setup, platforms) +
        text.substring(end);
    final updated = _withRelated(withSetup, related);
    if (updated == null) {
      problems.add('${readme.path}: no "Testing" section.');
      continue;
    }
    if (updated == text) continue;
    if (check) {
      problems.add(
        '${readme.path} is out of date: run '
        'dart run tool/generate_setup_docs.dart',
      );
    } else {
      readme.writeAsStringSync(updated);
      stdout.writeln('Updated ${readme.path}');
    }
  }
  if (problems.isNotEmpty) {
    problems.forEach(stderr.writeln);
    exitCode = 1;
  }
}

String _gettingStarted(PackageSetup setup, List<String> platforms) {
  final steps = <String>[
    'Add the package:\n\n'
        '${_block('bash', ['flutter pub add ${setup.package}'])}',
  ];
  if (platforms.contains('ios')) {
    final keys = setup.infoPlist.where((e) => e.readme).toList();
    steps.add(
      keys.isEmpty
          ? 'iOS: no setup.'
          : 'iOS: add to `ios/Runner/Info.plist`. Without the usage '
                'description, the call throws `GrantConfigurationException` '
                'instead of letting iOS end the app.\n\n'
                '${_block('xml', [for (final e in keys) ...e.snippet])}',
    );
    for (final c in setup.capabilities) {
      steps.add(
        'iOS: add the ${c.name} capability to the Runner target in Xcode '
        '(Signing & Capabilities).',
      );
    }
  }
  if (platforms.contains('android')) {
    final entries = setup.manifest.where((e) => e.readme).toList();
    steps.add(
      entries.isEmpty
          ? (setup.manifest.isEmpty
                ? 'Android: no setup.'
                : 'Android: no setup, except for the calls that '
                      '[Platform notes](#platform-notes) names.')
          : 'Android: add to `android/app/src/main/AndroidManifest.xml`. This '
                'package declares no runtime permissions, so the app chooses '
                'which ones it asks for.\n\n'
                '${_block('xml', [for (final e in entries) ..._manifestLines(e)])}',
    );
  }
  if (platforms.contains('web')) {
    steps.add(
      'Web: no setup. The page must be served over HTTPS (or from '
      'localhost); otherwise the status is `unsupported`.',
    );
  }
  final buffer = StringBuffer();
  for (final (i, step) in steps.indexed) {
    buffer.write('${i + 1}. $step\n\n');
  }
  buffer.write(
    'To check the setup, add '
    '[`grant_doctor`](https://pub.dev/packages/grant_doctor) and run it:\n\n'
    '```bash\n'
    'flutter pub add dev:grant_doctor\n'
    'dart run grant_doctor\n'
    '```\n',
  );
  return buffer.toString();
}

/// The list of the "Related packages" section, from the `related` entries
/// of grant_setup.json: another package of this repository and why to use
/// it. Null when there are none.
String? _relatedPackages(
  String package,
  Object? related,
  List<String> problems,
) {
  if (related == null) return null;
  final lines = <String>[];
  for (final entry in (related as List).cast<Map<String, Object?>>()) {
    final name = entry['package']! as String;
    final reason = entry['reason']! as String;
    if (name == package || !File('packages/$name/pubspec.yaml').existsSync()) {
      problems.add(
        '$package: "related" names $name, which is not another '
        'package of this repository.',
      );
    }
    if (lines.any((l) => l.startsWith('- [`$name`]'))) {
      problems.add('$package: "related" names $name twice.');
    }
    if (!reason.endsWith('.')) {
      problems.add('$package: the reason for $name does not end with ".".');
    }
    lines.add('- [`$name`](https://pub.dev/packages/$name): $reason\n');
  }
  return lines.isEmpty ? null : lines.join();
}

/// [text] with its "Related packages" section, before "Testing", set to
/// [list]: added, replaced, or removed when [list] is null. Null when the
/// README has no "Testing" section.
String? _withRelated(String text, String? list) {
  var result = text;
  final start = result.indexOf(_related);
  if (start >= 0) {
    final end = result.indexOf('\n## ', start + 1);
    if (end < 0) return null;
    result = result.substring(0, start) + result.substring(end);
  }
  final testing = result.indexOf(_testing);
  if (testing < 0) return null;
  if (list == null) return result;
  return '${result.substring(0, testing)}$_related\n$list'
      '${result.substring(testing)}';
}

/// The README lines of a manifest entry, with a comment when it depends on
/// the app's targetSdk.
List<String> _manifestLines(ManifestEntry e) => [
  if (e.targetSdk case final target?)
    '<!-- Only if the app targets API $target or later. -->',
  if (e.maxSdkFromTargetSdk case final target?)
    '<!-- Leave out maxSdkVersion if the app targets an API level below '
        '$target. -->',
  e.snippet,
];

String _block(String language, List<String> lines) =>
    '   ```$language\n${lines.map((l) => '   $l\n').join()}   ```';

/// The Info.plist keys and Android permissions that the package's code
/// names, compared with grant_setup.json.
Iterable<String> _checkData(Directory dir, PackageSetup setup) sync* {
  final dart = _sources(Directory('${dir.path}/lib'), '.dart');
  final swift = _sources(Directory('${dir.path}/ios'), '.swift');

  final androidInCode = {
    for (final m in RegExp(
      // android.permission.*, and others such as
      // com.android.voicemail.permission.ADD_VOICEMAIL.
      r"'((?:android|com\.android\.[a-z]+)\.permission\.[A-Za-z0-9_.]*)'",
    ).allMatches(dart))
      m.group(1)!,
  };
  final androidInData = {for (final e in setup.manifest) e.name};
  for (final p in androidInCode) {
    if (p.endsWith('.')) {
      // A prefix, such as the Health Connect permissions.
      if (!androidInData.any((d) => d.startsWith(p))) {
        yield '${setup.package}: grant_setup.json has no $p* permission.';
      }
    } else if (!androidInData.contains(p)) {
      yield '${setup.package}: grant_setup.json lacks $p, which the code asks for.';
    }
  }
  for (final p in androidInData) {
    if (!androidInCode.contains(p) &&
        !androidInCode.any((c) => c.endsWith('.') && p.startsWith(c))) {
      yield '${setup.package}: grant_setup.json lists $p, which the code does not use.';
    }
  }
  for (final permission in setup.permissions) {
    for (final p in permission.manifest.expand((r) => r.anyOf)) {
      if (!setup.manifest.any((e) => matchesPermission(p, e.name))) {
        yield '${setup.package}: grant.${permission.getter} needs $p, '
            'which the manifest list lacks.';
      }
    }
    for (final r in permission.manifest) {
      for (final p in r.anyOf) {
        final e = setup.manifestEntry(p);
        // An entry to declare only for newer targets must not be needed by
        // any requirement without that condition.
        if (e.targetSdk != null && e.targetSdk != r.targetSdk) {
          yield '${setup.package}: grant.${permission.getter} needs $p '
              'without the targetSdk ${e.targetSdk} of its manifest entry.';
        }
        // The README's maxSdkVersion must cover every version that needs it,
        // for apps that target the version its comment names.
        if (e.maxSdkVersion case final max?) {
          final to = r.to;
          if (to == null || max < to) {
            yield '${setup.package}: the README declares $p up to API $max, '
                'but grant.${permission.getter} needs it up to '
                '${to == null ? 'the latest version' : 'API $to'}.';
          } else if (r.toFromTargetSdk != null &&
              e.maxSdkFromTargetSdk != r.toFromTargetSdk) {
            yield '${setup.package}: $p needs maxSdkFromTargetSdk '
                '${r.toFromTargetSdk} in its manifest entry.';
          }
        }
      }
    }
    for (final k in permission.infoPlist.expand((r) => r.anyOf)) {
      if (!setup.infoPlist.any((e) => e.key == k)) {
        yield '${setup.package}: grant.${permission.getter} needs $k, '
            'which the Info.plist list lacks.';
      }
    }
  }

  final iosInCode = {
    for (final m in RegExp(
      r'\b(NS[A-Za-z]+(?:UsageDescription|UsageDescriptionDictionary)|NSBonjourServices)\b',
    ).allMatches('$dart\n$swift'))
      m.group(1)!,
  };
  final iosInData = {for (final e in setup.infoPlist) e.key};
  for (final k in iosInCode.difference(iosInData)) {
    yield '${setup.package}: grant_setup.json lacks $k, which the code checks.';
  }
  for (final k in iosInData.difference(iosInCode)) {
    yield '${setup.package}: grant_setup.json lists $k, which the code does not check.';
  }
}

String _sources(Directory dir, String extension) {
  if (!dir.existsSync()) return '';
  final buffer = StringBuffer();
  for (final file in dir.listSync(recursive: true).whereType<File>()) {
    if (file.path.endsWith(extension) && !file.path.contains('/.build/')) {
      buffer.writeln(file.readAsStringSync());
    }
  }
  return buffer.toString();
}
