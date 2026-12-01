import 'dart:convert';

/// What a grant permission package needs from the app, read from the
/// `grant_setup.json` file at the root of the package.
final class PackageSetup {
  /// Creates a setup.
  const PackageSetup({
    required this.package,
    this.infoPlist = const [],
    this.capabilities = const [],
    this.manifest = const [],
    this.permissions = const [],
  });

  /// Parses the contents of a `grant_setup.json` file of [package].
  factory PackageSetup.parse(String package, String json) {
    final root = jsonDecode(json) as Map<String, Object?>;
    final ios = (root['ios'] as Map<String, Object?>?) ?? const {};
    final android = (root['android'] as Map<String, Object?>?) ?? const {};
    return PackageSetup(
      package: package,
      infoPlist: [
        for (final e in _list(ios['infoPlist']))
          PlistEntry.fromJson(e as Map<String, Object?>),
      ],
      capabilities: [
        for (final e in _list(ios['capabilities']))
          Capability.fromJson(e as Map<String, Object?>),
      ],
      manifest: [
        for (final e in _list(android['manifest']))
          ManifestEntry.fromJson(e as Map<String, Object?>),
      ],
      permissions: [
        for (final e in _list(root['permissions']))
          PermissionSetup.fromJson(e as Map<String, Object?>),
      ],
    );
  }

  /// The package name, such as `grant_camera`.
  final String package;

  /// The Info.plist keys, in the order the README lists them.
  final List<PlistEntry> infoPlist;

  /// The Xcode capabilities the permissions may need.
  final List<Capability> capabilities;

  /// The manifest permissions, in the order the README lists them.
  final List<ManifestEntry> manifest;

  /// The permissions of the package, the first one being the main one.
  final List<PermissionSetup> permissions;

  /// The Info.plist entry for [key].
  PlistEntry plistEntry(String key) => infoPlist.firstWhere(
    (e) => e.key == key,
    orElse: () => PlistEntry(key: key),
  );

  /// The capability with [entitlement].
  Capability capability(String entitlement) => capabilities.firstWhere(
    (c) => c.entitlement == entitlement,
    orElse: () => Capability(name: entitlement, entitlement: entitlement),
  );

  /// The manifest entry for [name]. A name that ends with `*` stands for
  /// every permission with that prefix, and matches the first listed one.
  ManifestEntry manifestEntry(String name) => manifest.firstWhere(
    (e) => matchesPermission(name, e.name),
    orElse: () => ManifestEntry(name: name),
  );
}

/// Whether [declared] is [pattern], or starts with it when it ends with `*`.
bool matchesPermission(String pattern, String declared) => pattern.endsWith('*')
    ? declared.startsWith(pattern.substring(0, pattern.length - 1))
    : declared == pattern;

List<Object?> _list(Object? value) => (value as List<Object?>?) ?? const [];

List<String> _strings(List<Object?> list) => [
  for (final e in list) e! as String,
];

/// An Info.plist key.
final class PlistEntry {
  /// Creates an entry.
  const PlistEntry({
    required this.key,
    this.array,
    this.readme = true,
    this.note,
  });

  /// Reads an entry.
  factory PlistEntry.fromJson(Map<String, Object?> json) => PlistEntry(
    key: json['key']! as String,
    array: switch (json['array']) {
      null => null,
      final Object? a => switch (_strings(a! as List<Object?>)) {
        [] => throw const FormatException('empty "array"'),
        final values => values,
      },
    },
    readme: json['readme'] as bool? ?? true,
    note: json['note'] as String?,
  );

  /// The key, such as `NSCameraUsageDescription`.
  final String key;

  /// Example values when the key holds an array (such as
  /// `NSBonjourServices`); null for a usage description string.
  final List<String>? array;

  /// Whether the README lists it.
  final bool readme;

  /// When it is needed, if not always.
  final String? note;

  /// The lines to add to Info.plist.
  List<String> get snippet => [
    '<key>$key</key>',
    if (array case final values?) ...[
      '<array>',
      for (final v in values) '  <string>$v</string>',
      '</array>',
    ] else
      '<string>Explain why the app needs it.</string>',
  ];
}

/// An Xcode capability, found as an entitlement of the Runner target.
final class Capability {
  /// Creates a capability.
  const Capability({required this.name, required this.entitlement});

  /// Reads a capability.
  factory Capability.fromJson(Map<String, Object?> json) => Capability(
    name: json['name']! as String,
    entitlement: json['entitlement']! as String,
  );

  /// The name in Xcode, such as `Siri`.
  final String name;

  /// The entitlement key, such as `com.apple.developer.siri`.
  final String entitlement;
}

/// A `<uses-permission>` entry of AndroidManifest.xml.
final class ManifestEntry {
  /// Creates an entry.
  const ManifestEntry({
    required this.name,
    this.maxSdkVersion,
    this.usesPermissionFlags,
    this.targetSdk,
    this.maxSdkFromTargetSdk,
    this.readme = true,
    this.note,
  });

  /// Reads an entry.
  factory ManifestEntry.fromJson(Map<String, Object?> json) => ManifestEntry(
    name: json['name']! as String,
    maxSdkVersion: json['maxSdkVersion'] as int?,
    usesPermissionFlags: json['usesPermissionFlags'] as String?,
    targetSdk: json['targetSdk'] as int?,
    maxSdkFromTargetSdk: json['maxSdkFromTargetSdk'] as int?,
    readme: json['readme'] as bool? ?? true,
    note: json['note'] as String?,
  );

  /// The permission, such as `android.permission.CAMERA`.
  final String name;

  /// The `android:maxSdkVersion` attribute, if any.
  final int? maxSdkVersion;

  /// The `android:usesPermissionFlags` attribute, if any.
  final String? usesPermissionFlags;

  /// Declare it only when the app targets this API level or later.
  final int? targetSdk;

  /// [maxSdkVersion] is right only for apps that target this API level or
  /// later; others leave it out.
  final int? maxSdkFromTargetSdk;

  /// Whether the README lists it.
  final bool readme;

  /// When it is needed, if not always.
  final String? note;

  /// This entry without [maxSdkVersion].
  ManifestEntry withoutMaxSdk() => ManifestEntry(
    name: name,
    usesPermissionFlags: usesPermissionFlags,
    targetSdk: targetSdk,
    readme: readme,
    note: note,
  );

  /// The line to add to AndroidManifest.xml.
  String get snippet => [
    '<uses-permission android:name="$name"',
    if (usesPermissionFlags case final flags?)
      ' android:usesPermissionFlags="$flags"',
    if (maxSdkVersion case final max?) ' android:maxSdkVersion="$max"',
    ' />',
  ].join();
}

/// A requirement: the app needs at least one entry of [anyOf] on the OS
/// versions from [from] to [to] (both included; null means no limit).
///
/// For Android the versions are API levels; for iOS, major versions.
final class Requirement {
  /// Creates a requirement.
  const Requirement(
    this.anyOf, {
    this.from,
    this.to,
    this.targetSdk,
    this.toFromTargetSdk,
  });

  /// Reads a requirement: a list of entries, or an object with `anyOf` and
  /// optionally `from` and `to`.
  factory Requirement.fromJson(Object? json) => switch (json) {
    List<Object?> list => Requirement(_strings(list)),
    Map<String, Object?> map => Requirement(
      _strings(map['anyOf']! as List<Object?>),
      from: map['from'] as int?,
      to: map['to'] as int?,
      targetSdk: map['targetSdk'] as int?,
      toFromTargetSdk: map['toFromTargetSdk'] as int?,
    ),
    _ => throw const FormatException('a requirement is a list or an object'),
  };

  /// The entries, any one of which is enough.
  final List<String> anyOf;

  /// The first OS version that needs it, if not every one.
  final int? from;

  /// The last OS version that needs it, if not every one.
  final int? to;

  /// Android: needed only when the app targets this API level or later.
  final int? targetSdk;

  /// Android: [to] applies only when the app targets this API level or
  /// later; apps that target an earlier one need it on every version.
  final int? toFromTargetSdk;

  /// This requirement for an app that targets [appTargetSdk] (null when
  /// unknown, which keeps every version that may need it).
  Requirement forTarget(int? appTargetSdk) =>
      toFromTargetSdk == null ||
          (appTargetSdk != null && appTargetSdk >= toFromTargetSdk!)
      ? this
      : Requirement(anyOf, from: from, targetSdk: targetSdk);

  /// Whether an app whose oldest supported version is [minimum] needs it.
  bool neededFrom(int minimum) => to == null || to! >= minimum;
}

/// What one permission of a package, such as `grant.photosAdd`, needs.
final class PermissionSetup {
  /// Creates a permission setup.
  const PermissionSetup({
    required this.getter,
    this.infoPlist = const [],
    this.capabilities = const [],
    this.manifest = const [],
  });

  /// Reads a permission setup.
  factory PermissionSetup.fromJson(Map<String, Object?> json) {
    final ios = (json['ios'] as Map<String, Object?>?) ?? const {};
    final android = (json['android'] as Map<String, Object?>?) ?? const {};
    final getter = json['getter']! as String;
    // A Dart identifier: it becomes part of a pattern and of the report.
    if (!RegExp(r'^[A-Za-z_$][\w$]*$').hasMatch(getter)) {
      throw const FormatException('invalid getter');
    }
    return PermissionSetup(
      getter: getter,
      infoPlist: _requirements(ios['require']),
      capabilities: _strings(_list(ios['capabilities'])),
      manifest: _requirements(android['require']),
    );
  }

  /// The getter on `grant`, such as `photosAdd`.
  final String getter;

  /// The Info.plist requirements (iOS versions).
  final List<Requirement> infoPlist;

  /// The entitlements of the Xcode capabilities it needs.
  final List<String> capabilities;

  /// The manifest requirements (Android API levels).
  final List<Requirement> manifest;

  static List<Requirement> _requirements(Object? value) => [
    for (final r in _list(value)) Requirement.fromJson(r),
  ];
}
