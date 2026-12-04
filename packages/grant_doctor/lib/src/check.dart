import 'dart:io';

import 'plist.dart';
import 'project.dart';
import 'setup.dart';

/// How serious a finding is.
enum Severity {
  /// The app is set up for it.
  ok,

  /// Something the app needs is missing: the call would throw
  /// `GrantConfigurationException` (or iOS would end the app).
  error,

  /// Worth knowing, but not needed.
  info,
}

/// One result of the checks.
final class Finding {
  /// Creates a finding.
  const Finding(
    this.severity,
    this.subject,
    this.message, [
    this.lines = const [],
  ]);

  /// How serious it is.
  final Severity severity;

  /// What it is about, such as `grant.camera`.
  final String subject;

  /// What to do, or what was found.
  final String message;

  /// Lines to add, if any.
  final List<String> lines;
}

/// The findings for one platform file.
final class Section {
  /// Creates a section.
  const Section(this.title, this.findings);

  /// The platform and the file checked.
  final String title;

  /// The findings, in package order.
  final List<Finding> findings;
}

/// The result of checking an app.
final class DoctorReport {
  /// Creates a report.
  const DoctorReport(this.packages, this.sections, {this.outdated = const []});

  /// The grant packages found.
  final List<String> packages;

  /// The grant packages too old to have setup data, as `name version`.
  final List<String> outdated;

  /// The findings per platform.
  final List<Section> sections;

  /// The number of errors.
  int get errorCount =>
      [for (final s in sections) ...s.findings]
          .where((f) => f.severity == Severity.error)
          .length;
}

/// Checks [project] against the setups of the grant packages it uses.
DoctorReport checkProject(AppProject project) {
  final setups = project.packageSetups();
  final source = project.libSource;
  final checked = [
    for (final setup in setups) (setup, _checkedPermissions(setup, source)),
  ];
  return DoctorReport(
    [for (final s in setups) s.package],
    [
      if (project.infoPlist case final plist?)
        Section(
          'iOS (ios/Runner/Info.plist)',
          _checkIos(project, plist.existsSync() ? plist : null, checked),
        ),
      if (project.androidManifest case final manifest?)
        Section(
          'Android (android/app/src/main/AndroidManifest.xml)',
          _checkAndroid(
            project,
            manifest.existsSync() ? manifest : null,
            checked,
          ),
        ),
    ],
    outdated: project.outdatedPackages(),
  );
}

typedef _Permissions = ({
  List<PermissionSetup> used,
  List<PermissionSetup> skipped,
});

typedef _Checked = (PackageSetup, _Permissions);

/// The permissions of [setup] to check, and the ones skipped: those whose
/// getter the app's code names as `grant.<getter>`, or the main one if it
/// names none.
_Permissions _checkedPermissions(PackageSetup setup, String source) {
  final used = [
    for (final p in setup.permissions)
      if (RegExp('\\bgrant\\s*\\.\\s*${RegExp.escape(p.getter)}\\b')
          .hasMatch(source))
        p,
  ];
  if (used.isEmpty && setup.permissions.isNotEmpty) {
    used.add(setup.permissions.first);
  }
  return (
    used: used,
    skipped: [
      for (final p in setup.permissions)
        if (!used.contains(p)) p,
    ],
  );
}

String _range(String platform, Requirement r) => switch ((r.from, r.to)) {
  (null, null) => '',
  (final from?, null) => ' ($platform $from and later)',
  (null, final to?) => ' ($platform $to and earlier)',
  (final from?, final to?) => ' ($platform $from to $to)',
};

List<Finding> _checkIos(
  AppProject project,
  File? plistFile,
  List<_Checked> checked,
) {
  final needsIos = checked.any(
    (c) => c.$2.used.any(
      (p) => p.infoPlist.isNotEmpty || p.capabilities.isNotEmpty,
    ),
  );
  if (!needsIos) return const [];
  if (plistFile == null) {
    return const [
      Finding(
        Severity.error,
        'Info.plist',
        'ios/Runner/Info.plist is missing.',
      ),
    ];
  }
  final plist = parsePlist(readText(plistFile));
  if (plist == null) {
    return const [
      Finding(
        Severity.error,
        'Info.plist',
        'ios/Runner/Info.plist is not an XML property list grant_doctor can '
            'read.',
      ),
    ];
  }
  final target = project.iosDeploymentTarget;
  final entitlements = _readEntitlements(project);
  final findings = <Finding>[
    Finding(
      Severity.info,
      'deployment target',
      'iOS ${target.version} (${target.source}); keys needed only by older '
          'versions are not checked.',
    ),
  ];
  for (final (setup, (:used, :skipped)) in checked) {
    final required = <String>{};
    for (final permission in used) {
      final subject = 'grant.${permission.getter}';
      final before = findings.length;
      var checkedAny = false;
      var uncertain = false;
      for (final r in permission.infoPlist) {
        required.addAll(r.anyOf);
        if (!r.neededFrom(target.version)) continue;
        checkedAny = true;
        final present = r.anyOf.where(plist.containsKey).toList();
        if (present.isEmpty) {
          findings.add(
            Finding(
              Severity.error,
              subject,
              r.anyOf.length == 1
                  ? 'add ${r.anyOf.single}${_range('iOS', r)}:'
                  : 'add one or more of these${_range('iOS', r)}:',
              [for (final key in r.anyOf) ...setup.plistEntry(key).snippet],
            ),
          );
          continue;
        }
        for (final key in present) {
          if (isSet(plist[key])) continue;
          findings.add(
            Finding(
              Severity.error,
              subject,
              setup.plistEntry(key).array == null
                  ? '$key is empty: write a sentence that tells the user '
                        'why the app needs it.'
                  : '$key is empty: add at least one value, such as '
                        '${setup.plistEntry(key).array!.first}.',
            ),
          );
        }
      }
      for (final entitlement in permission.capabilities) {
        final result = _checkCapability(
          setup.capability(entitlement),
          entitlement,
          entitlements,
          subject,
        );
        findings.addAll(result.findings);
        // A capability it could not check leaves the permission unconfirmed.
        if (!result.checked) uncertain = true;
      }
      final failed = findings
          .skip(before)
          .any((f) => f.severity == Severity.error);
      if (!failed &&
          (checkedAny || permission.capabilities.isNotEmpty) &&
          !uncertain) {
        findings.add(Finding(Severity.ok, subject, 'set up'));
      } else if (!failed &&
          findings.length == before &&
          permission.infoPlist.isNotEmpty) {
        findings.add(
          Finding(
            Severity.info,
            subject,
            'needs nothing from iOS ${target.version} on, so not checked.',
          ),
        );
      }
    }
    for (final entry in setup.infoPlist) {
      if (required.contains(entry.key) || plist.containsKey(entry.key)) {
        continue;
      }
      if (entry.note case final note?) {
        findings.add(
          Finding(Severity.info, setup.package, 'optional ${entry.key}: $note'),
        );
      }
    }
    for (final permission in skipped) {
      if (permission.infoPlist.isEmpty && permission.capabilities.isEmpty) {
        continue;
      }
      findings.add(_skipped(permission));
    }
  }
  return findings;
}

/// Per build configuration of the Runner target: its file (or why there is
/// none) and its entitlements, or null when the file cannot be read.
typedef _Entitlements =
    Map<String, ({String label, Map<String, Object?>? keys})>;

_Entitlements _readEntitlements(AppProject project) => {
  for (final MapEntry(key: config, value: (:path, :readable))
      in project.runnerEntitlements.entries)
    config: switch ((path, readable)) {
      (_, false) => (label: '$config (configuration not readable)', keys: null),
      (null, _) => (label: '$config (no entitlements file)', keys: const {}),
      (final p?, _) when p.contains(r'$') => (
        label: '$config ($p)',
        keys: null,
      ),
      (final p?, _) => switch (project.readIosFile(p)) {
        null => (label: '$config ($p, not found)', keys: null),
        final text => (label: '$config ($p)', keys: parsePlist(text)),
      },
    },
};

({List<Finding> findings, bool checked}) _checkCapability(
  Capability capability,
  String entitlement,
  _Entitlements entitlements,
  String subject,
) {
  final add =
      'add the ${capability.name} capability to the Runner target in Xcode '
      '(Signing & Capabilities).';
  if (entitlements.isEmpty) {
    return (
      findings: [
        Finding(
          Severity.info,
          subject,
          'could not read the Runner target in '
          'ios/Runner.xcodeproj/project.pbxproj; check it yourself: $add',
        ),
      ],
      checked: false,
    );
  }
  final lacking = [
    for (final (:label, :keys) in entitlements.values)
      if (keys != null && !isSet(keys[entitlement])) label,
  ];
  final unresolved = [
    for (final (:label, :keys) in entitlements.values)
      if (keys == null) label,
  ];
  return (
    findings: [
      if (unresolved.isNotEmpty)
        Finding(
          Severity.info,
          subject,
          'could not read the entitlements of ${unresolved.join(', ')}; '
          'check that they have $entitlement.',
        ),
      if (lacking.isNotEmpty)
        Finding(
          Severity.error,
          subject,
          '$add $entitlement is missing for ${lacking.join(', ')}.',
        ),
    ],
    checked: unresolved.isEmpty,
  );
}

/// A `<uses-permission>` entry: its `maxSdkVersion`, if any, and the
/// package whose manifest declares it (null for the app).
typedef _Declaration = ({int? maxSdk, String? package});

List<Finding> _checkAndroid(
  AppProject project,
  File? manifestFile,
  List<_Checked> checked,
) {
  final needsAndroid = checked.any(
    (c) => c.$2.used.any((p) => p.manifest.isNotEmpty),
  );
  if (!needsAndroid) return const [];
  if (manifestFile == null) {
    return const [
      Finding(
        Severity.error,
        'AndroidManifest.xml',
        'android/app/src/main/AndroidManifest.xml is missing.',
      ),
    ];
  }
  final app = _manifestPermissions(readText(manifestFile));
  // Plugins' manifests are merged into the app's, except for the entries
  // that the app removes with tools:node="remove". Where several declare a
  // permission, the widest declaration counts.
  final declared = <String, _Declaration>{};
  void declare(String name, int? maxSdk, String? package) {
    final current = declared[name];
    if (current == null ||
        (current.maxSdk != null &&
            (maxSdk == null || maxSdk > current.maxSdk!))) {
      declared[name] = (maxSdk: maxSdk, package: package);
    }
  }

  for (final MapEntry(key: package, value: text)
      in project.pluginManifests().entries) {
    for (final MapEntry(key: name, value: e) in _manifestPermissions(
      text,
    ).entries) {
      if (!e.removed) declare(name, e.maxSdk, package);
    }
  }
  // The app's own entry wins over the plugins' attributes, unless it
  // removes maxSdkVersion with tools:remove.
  for (final MapEntry(key: name, value: e) in app.entries) {
    if (e.removed) {
      declared.remove(name);
    } else {
      declared[name] = (
        maxSdk: e.maxSdkRemoved
            ? null
            : e.maxSdk ?? (e.hasMaxSdk ? null : declared[name]?.maxSdk),
        package: null,
      );
    }
  }
  final minSdk = project.androidMinSdk;
  final findings = <Finding>[
    Finding(
      Severity.info,
      'minSdk',
      'API ${minSdk.version} (${minSdk.source}); entries needed only by '
          'older versions are not checked.',
    ),
    for (final other in project.otherManifests)
      Finding(
        Severity.info,
        'android/app/src/$other',
        'has its own AndroidManifest.xml; only the main one is checked.',
      ),
  ];
  for (final (setup, (:used, :skipped)) in checked) {
    final required = <String>{};
    for (final permission in used) {
      final subject = 'grant.${permission.getter}';
      final before = findings.length;
      var checkedAny = false;
      final appTarget = project.androidTargetSdk;
      final notChecked = <String>{};
      // With a targetSdk it cannot read, it assumes a current one.
      final resolved = [
        for (final r in permission.manifest)
          r.forTarget(appTarget ?? r.toFromTargetSdk),
      ];
      for (final (i, requirement) in permission.manifest.indexed) {
        required.addAll(requirement.anyOf);
        final r = resolved[i];
        if (!r.neededFrom(minSdk.version)) {
          notChecked.add('it needs it only up to API ${r.to}');
          continue;
        }
        if (r.targetSdk case final target?) {
          if (appTarget != null && appTarget < target) {
            for (final p in r.anyOf.where(declared.containsKey)) {
              if (declared[p]!.package != null) continue;
              // Another requirement for this target may still need it.
              if (resolved.any(
                (o) =>
                    o != r &&
                    o.targetSdk == null &&
                    o.neededFrom(minSdk.version) &&
                    o.anyOf.any((q) => matchesPermission(q, p)),
              )) {
                continue;
              }
              findings.add(
                Finding(
                  Severity.info,
                  subject,
                  'remove $p: the app targets API $appTarget, and Android '
                  'asks apps that target versions before API $target not to '
                  'declare it.',
                ),
              );
            }
            notChecked.add(
              'it needs it only for apps that target API $target or later',
            );
            continue;
          }
          if (appTarget == null) {
            final present = r.anyOf.any(
              (p) => declared.keys.any((d) => matchesPermission(p, d)),
            );
            findings.add(
              Finding(
                Severity.info,
                subject,
                present
                    ? 'could not read targetSdk; ${r.anyOf.join(' or ')} is '
                          'needed only when the app targets API $target or '
                          'later.'
                    : 'could not read targetSdk; when the app targets API '
                          '$target or later, add ${r.anyOf.join(' or ')}.',
              ),
            );
            continue;
          }
        }
        checkedAny = true;
        final matches = [
          for (final p in r.anyOf)
            for (final MapEntry(key: name, value: d) in declared.entries)
              if (matchesPermission(p, name)) (name: name, declaration: d),
        ];
        if (matches.any((m) => _covers(m.declaration, r))) {
          final target = requirement.toFromTargetSdk;
          if (appTarget == null && target != null) {
            if (!matches.any(
              (m) => _covers(m.declaration, requirement.forTarget(null)),
            )) {
              findings.add(
                Finding(
                  Severity.info,
                  subject,
                  'could not read targetSdk; if the app targets an API level '
                  'below $target, remove android:maxSdkVersion from '
                  '${matches.first.name}.',
                ),
              );
            }
          }
          continue;
        }
        if (matches.isNotEmpty) {
          final m = matches.first;
          findings.add(
            Finding(
              Severity.error,
              subject,
              '${m.name} is declared with android:maxSdkVersion='
              '"${m.declaration.maxSdk}"${m.declaration.package == null ? '' : ' (by ${m.declaration.package})'}, '
              'but grant asks for it up to '
              '${r.to == null ? 'the latest Android version' : 'API ${r.to}'}'
              '${appTarget != null && requirement.toFromTargetSdk != null && r.to == null ? ' (the app targets API $appTarget)' : ''}: '
              '${r.to == null ? 'remove maxSdkVersion' : 'raise it to ${r.to}'}.',
            ),
          );
          continue;
        }
        final entries = [
          for (final p in r.anyOf)
            switch (setup.manifestEntry(p)) {
              // Keep maxSdkVersion only where it covers every version this
              // app needs the entry on.
              final e
                  when e.maxSdkVersion != null &&
                      ((appTarget == null && e.maxSdkFromTargetSdk != null) ||
                          resolved.any(
                            (o) =>
                                o.neededFrom(minSdk.version) &&
                                o.anyOf.any(
                                  (q) => matchesPermission(q, e.name),
                                ) &&
                                !_covers((
                                  maxSdk: e.maxSdkVersion,
                                  package: null,
                                ), o),
                          )) =>
                e.withoutMaxSdk(),
              final e => e,
            },
        ];
        final shown = entries.where((e) => e.readme).toList();
        final hidden = [
          for (final e in entries)
            if (!e.readme) e.name,
        ];
        findings.add(
          Finding(
            Severity.error,
            subject,
            r.anyOf.length == 1
                ? 'add ${r.anyOf.single}${_range('API', r)}:'
                : shown.length == 1 && hidden.isNotEmpty
                ? 'add ${shown.single.name}${_range('API', r)} '
                      '(or ${hidden.join(', ')}):'
                : 'add one or more of these${_range('API', r)}'
                      '${shown.isNotEmpty && hidden.isNotEmpty ? ' (or ${hidden.join(', ')})' : ''}:',
            [for (final e in shown.isEmpty ? entries : shown) e.snippet],
          ),
        );
      }
      final failed = findings
          .skip(before)
          .any((f) => f.severity == Severity.error);
      if (!failed && checkedAny) {
        findings.add(Finding(Severity.ok, subject, 'set up'));
      } else if (!failed &&
          findings.length == before &&
          notChecked.isNotEmpty) {
        findings.add(
          Finding(
            Severity.info,
            subject,
            'not checked: ${notChecked.join(', and ')} (minSdk '
            '${minSdk.version}${appTarget == null ? '' : ', targetSdk $appTarget'}).',
          ),
        );
      }
    }
    for (final entry in setup.manifest) {
      if (required.any((p) => matchesPermission(p, entry.name)) ||
          declared.containsKey(entry.name)) {
        continue;
      }
      if (entry.note case final note?) {
        findings.add(
          Finding(
            Severity.info,
            setup.package,
            'optional ${entry.name}: $note',
          ),
        );
      }
    }
    for (final permission in skipped) {
      if (permission.manifest.isEmpty) continue;
      findings.add(_skipped(permission));
    }
  }
  return findings;
}

/// Whether [d] is declared on every API level that [r] needs.
bool _covers(_Declaration d, Requirement r) =>
    d.maxSdk == null || (r.to != null && d.maxSdk! >= r.to!);

Finding _skipped(PermissionSetup permission) => Finding(
  Severity.info,
  'grant.${permission.getter}',
  'no grant.${permission.getter} in lib/, so not checked.',
);

/// The `<uses-permission>` (and `<uses-permission-sdk-23>`) entries of a
/// manifest, by name.
Map<String, ({int? maxSdk, bool hasMaxSdk, bool maxSdkRemoved, bool removed})>
_manifestPermissions(String manifest) {
  String? attribute(String attributes, String name) =>
      RegExp('$name\\s*=\\s*(["\'])(.*?)\\1').firstMatch(attributes)?.group(2);
  return {
    for (final m in RegExp(
      r'<uses-permission(?:-sdk-23)?\b([^>]*)>',
    ).allMatches(manifest.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '')))
      ?attribute(m.group(1)!, 'android:name'): (
        maxSdk: int.tryParse(
          attribute(m.group(1)!, 'android:maxSdkVersion') ?? '',
        ),
        hasMaxSdk: attribute(m.group(1)!, 'android:maxSdkVersion') != null,
        maxSdkRemoved:
            attribute(
              m.group(1)!,
              'tools:remove',
            )?.contains('android:maxSdkVersion') ??
            false,
        removed: attribute(m.group(1)!, 'tools:node') == 'remove',
      ),
  };
}
