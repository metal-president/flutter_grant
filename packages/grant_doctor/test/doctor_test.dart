import 'dart:convert';
import 'dart:io';

import 'package:grant_doctor/grant_doctor.dart';
import 'package:test/test.dart';

const _cameraSetup = '''
{
  "ios": {"infoPlist": [{"key": "NSCameraUsageDescription"}]},
  "android": {"manifest": [{"name": "android.permission.CAMERA"}]},
  "permissions": [
    {
      "getter": "camera",
      "ios": {"require": [["NSCameraUsageDescription"]]},
      "android": {"require": [["android.permission.CAMERA"]]}
    }
  ]
}
''';

const _photosSetup = '''
{
  "ios": {
    "infoPlist": [
      {"key": "NSPhotoLibraryUsageDescription"},
      {"key": "NSPhotoLibraryAddUsageDescription"}
    ]
  },
  "android": {
    "manifest": [
      {"name": "android.permission.READ_MEDIA_IMAGES"},
      {"name": "android.permission.READ_MEDIA_VIDEO"},
      {"name": "android.permission.READ_MEDIA_VISUAL_USER_SELECTED", "note": "Selected photos."},
      {"name": "android.permission.WRITE_EXTERNAL_STORAGE", "maxSdkVersion": 28}
    ]
  },
  "permissions": [
    {
      "getter": "photos",
      "ios": {"require": [["NSPhotoLibraryUsageDescription"]]},
      "android": {"require": [["android.permission.READ_MEDIA_IMAGES", "android.permission.READ_MEDIA_VIDEO"]]}
    },
    {
      "getter": "photosAdd",
      "ios": {"require": [["NSPhotoLibraryAddUsageDescription"]]},
      "android": {"require": [["android.permission.WRITE_EXTERNAL_STORAGE"]]}
    }
  ]
}
''';

const _photosSetupWithRanges = '''
{
  "android": {
    "manifest": [
      {"name": "android.permission.READ_MEDIA_IMAGES"},
      {"name": "android.permission.READ_EXTERNAL_STORAGE", "maxSdkVersion": 32}
    ]
  },
  "permissions": [
    {
      "getter": "photos",
      "android": {
        "require": [
          {"anyOf": ["android.permission.READ_MEDIA_IMAGES"], "from": 33},
          {"anyOf": ["android.permission.READ_EXTERNAL_STORAGE"], "to": 32}
        ]
      }
    }
  ]
}
''';

const _locationSetup = '''
{
  "android": {
    "manifest": [
      {"name": "android.permission.ACCESS_FINE_LOCATION"},
      {"name": "android.permission.ACCESS_COARSE_LOCATION", "readme": false}
    ]
  },
  "permissions": [
    {
      "getter": "location",
      "android": {
        "require": [
          [
            "android.permission.ACCESS_FINE_LOCATION",
            "android.permission.ACCESS_COARSE_LOCATION"
          ]
        ]
      }
    }
  ]
}
''';

const _siriSetup = '''
{
  "ios": {
    "infoPlist": [{"key": "NSSiriUsageDescription"}],
    "capabilities": [{"name": "Siri", "entitlement": "com.apple.developer.siri"}]
  },
  "permissions": [
    {
      "getter": "siri",
      "ios": {"require": [["NSSiriUsageDescription"]], "capabilities": ["com.apple.developer.siri"]}
    }
  ]
}
''';

const _healthSetup = '''
{
  "android": {
    "manifest": [{"name": "android.permission.health.READ_HEART_RATE"}]
  },
  "permissions": [
    {"getter": "health", "android": {"require": [["android.permission.health.*"]]}}
  ]
}
''';

String _plist(Map<String, String> entries) =>
    '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
${[for (final MapEntry(:key, :value) in entries.entries) '  <key>$key</key>\n  <string>$value</string>'].join('\n')}
</dict>
</plist>
''';

String _manifest(List<String> lines) =>
    '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">
${lines.map((l) => '    $l').join('\n')}
    <application android:label="app" />
</manifest>
''';

/// A temporary app that depends on the given grant packages.
class _App {
  _App(
    Map<String, String> setups, {
    List<String> devOnly = const [],
    Map<String, String> plugins = const {},
    Map<String, String> old = const {},
  }) {
    root = Directory.systemTemp.createTempSync('grant_doctor_test');
    final app = Directory('${root.path}/app')..createSync();
    directory = app;
    File('${app.path}/pubspec.yaml').writeAsStringSync('name: app\n');
    final packages = [
      for (final MapEntry(key: name, value: json) in setups.entries)
        _package(name, json),
      for (final MapEntry(key: name, value: manifest) in plugins.entries)
        _plugin(name, manifest),
      for (final MapEntry(key: name, value: version) in old.entries)
        _old(name, version),
    ];
    Directory('${app.path}/.dart_tool').createSync();
    File('${app.path}/.dart_tool/package_config.json').writeAsStringSync(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          for (final name in packages)
            {'name': name, 'rootUri': '../../packages/$name'},
          {'name': 'app', 'rootUri': '../'},
        ],
      }),
    );
    File('${app.path}/.dart_tool/package_graph.json').writeAsStringSync(
      jsonEncode({
        'roots': ['app'],
        'packages': [
          {
            'name': 'app',
            'dependencies': [
              for (final p in packages)
                if (!devOnly.contains(p)) p,
            ],
            'devDependencies': devOnly,
          },
          for (final p in packages) {'name': p, 'dependencies': <String>[]},
        ],
        'configVersion': 1,
      }),
    );
  }

  late final Directory root;
  late final Directory directory;

  String _package(String name, String json) {
    final dir = Directory('${root.path}/packages/$name')
      ..createSync(recursive: true);
    File('${dir.path}/grant_setup.json').writeAsStringSync(json);
    return name;
  }

  String _old(String name, String version) {
    File('${root.path}/packages/$name/pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync('name: $name\nversion: $version\n');
    return name;
  }

  String _plugin(String name, String manifest) {
    File('${root.path}/packages/$name/android/src/main/AndroidManifest.xml')
      ..createSync(recursive: true)
      ..writeAsStringSync(manifest);
    return name;
  }

  void write(String path, String contents) {
    File('${directory.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(contents);
  }

  (int, String) run() {
    final out = StringBuffer();
    final code = runDoctor(directory, out: out);
    return (code, out.toString());
  }

  void delete() => root.deleteSync(recursive: true);
}

void main() {
  late _App app;

  tearDown(() => app.delete());

  test('passes when everything is declared', () {
    app = _App({'grant_camera': _cameraSetup})
      ..write(
        'ios/Runner/Info.plist',
        _plist({'NSCameraUsageDescription': 'To scan codes.'}),
      )
      ..write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<uses-permission android:name="android.permission.CAMERA" />',
        ]),
      );
    final (code, out) = app.run();
    expect(code, 0);
    expect(out, contains('✓ grant.camera: set up'));
    expect(out, contains('No problems found.'));
  });

  test('reports what is missing, with the lines to add', () {
    app = _App({'grant_camera': _cameraSetup})
      ..write('ios/Runner/Info.plist', _plist({}))
      ..write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<!-- <uses-permission android:name="android.permission.CAMERA" /> -->',
        ]),
      );
    final (code, out) = app.run();
    expect(code, 1);
    expect(out, contains('✗ grant.camera: add NSCameraUsageDescription:'));
    expect(out, contains('<key>NSCameraUsageDescription</key>'));
    expect(out, contains('✗ grant.camera: add android.permission.CAMERA:'));
    expect(
      out,
      contains('<uses-permission android:name="android.permission.CAMERA" />'),
    );
    expect(out, contains('2 problems found.'));
  });

  test('reports an empty usage description', () {
    app = _App({'grant_camera': _cameraSetup})
      ..write(
        'ios/Runner/Info.plist',
        _plist({'NSCameraUsageDescription': ' '}),
      );
    final (code, out) = app.run();
    expect(code, 1);
    expect(out, contains('NSCameraUsageDescription is empty'));
  });

  test('a permission removed with tools:node is not declared', () {
    app = _App({'grant_camera': _cameraSetup})
      ..write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<uses-permission android:name="android.permission.CAMERA" tools:node="remove" />',
        ]),
      );
    expect(app.run().$1, 1);
  });

  test('one entry of a group is enough, and optional ones are noted', () {
    app = _App({'grant_photos': _photosSetup})
      ..write('lib/main.dart', 'void f() => grant.photos.request();')
      ..write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />',
        ]),
      );
    final (code, out) = app.run();
    expect(code, 0);
    expect(out, contains('✓ grant.photos: set up'));
    expect(
      out,
      contains(
        'i grant_photos: optional '
        'android.permission.READ_MEDIA_VISUAL_USER_SELECTED: Selected photos.',
      ),
    );
    expect(out, contains('i grant.photosAdd: no grant.photosAdd in lib/'));
  });

  test('names an entry the README leaves out as the other choice', () {
    app = _App({'grant_location': _locationSetup})
      ..write('lib/main.dart', 'void f() => grant.location.request();')
      ..write('android/app/src/main/AndroidManifest.xml', _manifest([]));
    final (code, out) = app.run();
    expect(code, 1);
    expect(
      out,
      contains(
        '✗ grant.location: add android.permission.ACCESS_FINE_LOCATION '
        '(or android.permission.ACCESS_COARSE_LOCATION):\n'
        '      <uses-permission '
        'android:name="android.permission.ACCESS_FINE_LOCATION" />\n',
      ),
    );
    app.write(
      'android/app/src/main/AndroidManifest.xml',
      _manifest([
        '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />',
      ]),
    );
    expect(app.run().$2, contains('✓ grant.location: set up'));
  });

  test('checks the permissions the code uses', () {
    app = _App({'grant_photos': _photosSetup})
      ..write('lib/main.dart', 'void f() => grant.photosAdd.request();')
      ..write('ios/Runner/Info.plist', _plist({}));
    final (code, out) = app.run();
    expect(code, 1);
    expect(
      out,
      contains('✗ grant.photosAdd: add NSPhotoLibraryAddUsageDescription'),
    );
    expect(out, isNot(contains('✗ grant.photos:')));
    expect(out, contains('i grant.photos: no grant.photos in lib/'));
  });

  test('a group with a prefix matches any permission with it', () {
    app = _App({'grant_health': _healthSetup})
      ..write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<uses-permission android:name="android.permission.health.READ_STEPS" />',
        ]),
      );
    expect(app.run().$1, 0);
  });

  group('capabilities', () {
    // The parts of project.pbxproj that grant_doctor reads: the Runner
    // target's configurations, and an extension target's.
    String project({String? debug, String? release, String? extension}) {
      String config(String id, String name, String? entitlements) =>
          '\t\t$id /* $name */ = {\n'
          '\t\t\tisa = XCBuildConfiguration;\n'
          '\t\t\tbuildSettings = {\n'
          '${entitlements == null ? '' : '\t\t\t\tCODE_SIGN_ENTITLEMENTS = $entitlements;\n'}'
          '\t\t\t\tPRODUCT_NAME = "\$(TARGET_NAME)";\n'
          '\t\t\t};\n'
          '\t\t\tname = $name;\n'
          '\t\t};\n';
      return '// !\$*UTF8*\$!\n{\n'
          '${config('97C147061CF9000F007C117D', 'Debug', debug)}'
          '${config('97C147071CF9000F007C117D', 'Release', release)}'
          '${config('AAAAAAAAAAAAAAAAAAAAAAAA', 'Debug', extension)}'
          '\t\t97C147051CF9000F007C117D /* Build configuration list for PBXNativeTarget "Runner" */ = {\n'
          '\t\t\tisa = XCConfigurationList;\n'
          '\t\t\tbuildConfigurations = (\n'
          '\t\t\t\t97C147061CF9000F007C117D /* Debug */,\n'
          '\t\t\t\t97C147071CF9000F007C117D /* Release */,\n'
          '\t\t\t);\n'
          '\t\t};\n'
          '\t\tBBBBBBBBBBBBBBBBBBBBBBBB /* Build configuration list for PBXNativeTarget "Widget" */ = {\n'
          '\t\t\tisa = XCConfigurationList;\n'
          '\t\t\tbuildConfigurations = (\n'
          '\t\t\t\tAAAAAAAAAAAAAAAAAAAAAAAA /* Debug */,\n'
          '\t\t\t);\n'
          '\t\t};\n'
          '}\n';
    }

    const withSiri = '''
<plist version="1.0"><dict>
  <key>com.apple.developer.siri</key><true/>
</dict></plist>
''';

    _App siriApp() => _App({'grant_siri': _siriSetup})
      ..write(
        'ios/Runner/Info.plist',
        _plist({'NSSiriUsageDescription': 'To run shortcuts.'}),
      );

    test('missing when the Runner target has no entitlements file', () {
      app = siriApp()..write('ios/Runner.xcodeproj/project.pbxproj', project());
      final (code, out) = app.run();
      expect(code, 1);
      expect(out, contains('add the Siri capability'));
      expect(
        out,
        contains(
          'Debug (no entitlements file), Release (no entitlements file)',
        ),
      );
    });

    test('names the configurations whose file lacks it', () {
      app = siriApp()
        ..write(
          'ios/Runner.xcodeproj/project.pbxproj',
          project(
            debug: 'Runner/Runner.entitlements',
            release: '"Runner/Release.entitlements"',
          ),
        )
        ..write('ios/Runner/Runner.entitlements', withSiri)
        ..write('ios/Runner/Release.entitlements', '<plist><dict/></plist>');
      final (code, out) = app.run();
      expect(code, 1);
      expect(
        out,
        contains('missing for Release (Runner/Release.entitlements)'),
      );
      expect(out, isNot(contains('Debug (')));
    });

    test(
      'set up when every configuration has it; other targets do not count',
      () {
        app = siriApp()
          ..write(
            'ios/Runner.xcodeproj/project.pbxproj',
            project(
              debug: r'"$(SRCROOT)/Runner/Runner.entitlements"',
              release: 'Runner/Runner.entitlements',
              extension: 'Widget/Widget.entitlements',
            ),
          )
          ..write('ios/Runner/Runner.entitlements', withSiri)
          ..write('ios/Widget/Widget.entitlements', '<plist><dict/></plist>');
        final (code, out) = app.run();
        expect(code, 0, reason: out);
        expect(out, contains('✓ grant.siri: set up'));
      },
    );

    test('a path it cannot resolve is a note, not an error', () {
      app = siriApp()
        ..write(
          'ios/Runner.xcodeproj/project.pbxproj',
          project(
            debug: r'"$(CONFIG_DIR)/Runner.entitlements"',
            release: 'Runner/Runner.entitlements',
          ),
        )
        ..write('ios/Runner/Runner.entitlements', withSiri);
      final (code, out) = app.run();
      expect(code, 0, reason: out);
      expect(out, contains('could not read the entitlements of Debug'));
      expect(out, isNot(contains('✓ grant.siri')));
    });

    test('reads an SDK-conditional setting; a missing file is a note', () {
      app = siriApp()
        ..write(
          'ios/Runner.xcodeproj/project.pbxproj',
          project(
            debug: '"Runner/Runner.entitlements"',
            release: 'Runner/Missing.entitlements',
          ).replaceFirst(
            'CODE_SIGN_ENTITLEMENTS = "Runner/Runner.entitlements"',
            '"CODE_SIGN_ENTITLEMENTS[sdk=iphoneos*]" = "Runner/Runner.entitlements"',
          ),
        )
        ..write('ios/Runner/Runner.entitlements', withSiri);
      final (code, out) = app.run();
      expect(code, 0, reason: out);
      expect(out, contains('Release (Runner/Missing.entitlements, not found)'));
    });

    test('a note when the Xcode project cannot be read', () {
      app = siriApp();
      final (code, out) = app.run();
      expect(code, 0, reason: out);
      expect(out, contains('could not read the Runner target'));
      expect(out, isNot(contains('✓ grant.siri')));
    });
  });

  test('a getter on another object does not count as used', () {
    app = _App({'grant_photos': _photosSetup})
      ..write(
        'lib/main.dart',
        'void f() { album.photos; grant.photosAdd.request(); }',
      )
      ..write(
        'ios/Runner/Info.plist',
        _plist({'NSPhotoLibraryAddUsageDescription': 'To save photos.'}),
      );
    final (code, out) = app.run();
    expect(code, 0, reason: out);
    expect(out, contains('i grant.photos: no grant.photos in lib/'));
  });

  test('reports an empty array', () {
    app =
        _App({
          'grant_local_network': '''
{
  "ios": {
    "infoPlist": [
      {"key": "NSBonjourServices", "array": ["_myapp._tcp"]}
    ]
  },
  "permissions": [
    {"getter": "localNetwork", "ios": {"require": [["NSBonjourServices"]]}}
  ]
}
''',
        })..write(
          'ios/Runner/Info.plist',
          '<plist><dict><key>NSBonjourServices</key><array/></dict></plist>',
        );
    final (code, out) = app.run();
    expect(code, 1);
    expect(out, contains('NSBonjourServices is empty: add at least one value'));
  });

  test('asks for pub get when the package config does not list the app', () {
    app = _App({});
    File('${app.directory.path}/pubspec.yaml')
        .writeAsStringSync('name: other\n');
    final (code, out) = app.run();
    expect(code, 2);
    expect(out, contains('does not list other'));
  });

  test('notes flavor manifests', () {
    app = _App({'grant_camera': _cameraSetup})
      ..write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<uses-permission android:name="android.permission.CAMERA" />',
        ]),
      )
      ..write('android/app/src/free/AndroidManifest.xml', _manifest([]));
    final (code, out) = app.run();
    expect(code, 0);
    expect(
      out,
      contains('i android/app/src/free: has its own AndroidManifest.xml'),
    );
  });

  test('leaves out dev dependencies', () {
    app = _App({'grant_camera': _cameraSetup}, devOnly: ['grant_camera'])
      ..write('ios/Runner/Info.plist', _plist({}));
    final (code, out) = app.run();
    expect(code, 0);
    expect(out, contains('No grant permission packages found'));
  });

  test('skips platforms the app does not have', () {
    app = _App({'grant_camera': _cameraSetup});
    final (code, out) = app.run();
    expect(code, 0);
    expect(out, isNot(contains('iOS')));
    expect(out, isNot(contains('Android')));
  });

  test('asks for pub get when there is no package config', () {
    app = _App({});
    File('${app.directory.path}/.dart_tool/package_config.json').deleteSync();
    final (code, out) = app.run();
    expect(code, 2);
    expect(out, contains('flutter pub get'));
  });

  group('OS versions', () {
    test('skips what only versions below minSdk need', () {
      app = _App({'grant_photos': _photosSetupWithRanges})
        ..write(
          'android/app/build.gradle.kts',
          'android {\n  defaultConfig {\n    minSdk = 33 // Android 13\n  }\n}\n',
        )
        ..write(
          'android/app/src/main/AndroidManifest.xml',
          _manifest([
            '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />',
          ]),
        );
      final (code, out) = app.run();
      expect(code, 0, reason: out);
      expect(out, contains('i minSdk: API 33 (android/app/build.gradle.kts)'));
    });

    test('reads maxOf() of the minimums', () {
      app = _App({'grant_photos': _photosSetupWithRanges})
        ..write(
          'android/app/build.gradle.kts',
          'android {\n  defaultConfig {\n    minSdk = maxOf(24, 33)\n  }\n}\n',
        )
        ..write(
          'android/app/src/main/AndroidManifest.xml',
          _manifest([
            '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />',
          ]),
        );
      final (code, out) = app.run();
      expect(code, 0, reason: out);
      expect(
        out,
        contains(
          'i minSdk: API 33 (android/app/build.gradle.kts: maxOf(24, 33))',
        ),
      );
    });

    test('shows an expression it cannot read', () {
      app = _App({'grant_photos': _photosSetupWithRanges})
        ..write(
          'android/app/build.gradle.kts',
          'android {\n  defaultConfig {\n    minSdk = libs.versions.min.get().toInt()\n  }\n}\n',
        )
        ..write('android/app/src/main/AndroidManifest.xml', _manifest([]));
      final (_, out) = app.run();
      expect(
        out,
        contains('sets libs.versions.min.get().toInt(), read as grant'),
      );
    });

    test('checks them from grant\'s minimum', () {
      app = _App({'grant_photos': _photosSetupWithRanges})
        ..write(
          'android/app/build.gradle',
          'android {\n  defaultConfig {\n    minSdkVersion flutter.minSdkVersion\n  }\n}\n',
        )
        ..write(
          'android/app/src/main/AndroidManifest.xml',
          _manifest([
            '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />',
          ]),
        );
      final (code, out) = app.run();
      expect(code, 1);
      expect(out, contains('sets flutter.minSdkVersion, read as grant'));
      expect(
        out,
        contains(
          'add android.permission.READ_EXTERNAL_STORAGE (API 32 and earlier):',
        ),
      );
    });

    test('reports a maxSdkVersion below what grant needs', () {
      app = _App({'grant_photos': _photosSetupWithRanges})
        ..write(
          'android/app/src/main/AndroidManifest.xml',
          _manifest([
            '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />',
            '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="28" />',
          ]),
        );
      final (code, out) = app.run();
      expect(code, 1);
      expect(
        out,
        contains(
          'android.permission.READ_EXTERNAL_STORAGE is declared with '
          'android:maxSdkVersion="28", but grant asks for it up to API 32: '
          'raise it to 32.',
        ),
      );
    });

    test('a permission for newer targets is checked only for them', () {
      const localNetwork = '''
{
  "android": {
    "manifest": [{"name": "android.permission.ACCESS_LOCAL_NETWORK", "targetSdk": 37}]
  },
  "permissions": [
    {
      "getter": "localNetwork",
      "android": {
        "require": [
          {"anyOf": ["android.permission.ACCESS_LOCAL_NETWORK"], "from": 37, "targetSdk": 37}
        ]
      }
    }
  ]
}
''';
      app = _App({'grant_local_network': localNetwork})
        ..write('android/app/build.gradle.kts', 'targetSdk = 36\n')
        ..write('android/app/src/main/AndroidManifest.xml', _manifest([]));
      expect(app.run().$1, 0);

      app.write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK" />',
        ]),
      );
      var (code, out) = app.run();
      expect(code, 0);
      expect(out, contains('remove android.permission.ACCESS_LOCAL_NETWORK'));

      app
        ..write('android/app/build.gradle.kts', 'targetSdk = 37\n')
        ..write('android/app/src/main/AndroidManifest.xml', _manifest([]));
      expect(app.run().$1, 1);

      app.write(
        'android/app/build.gradle.kts',
        'targetSdk = flutter.targetSdkVersion\n',
      );
      (code, out) = app.run();
      expect(code, 0);
      expect(out, contains('when the app targets API 37 or later, add'));
    });

    test('skips keys that only iOS versions below the target need', () {
      // The Runner target's Debug sets its own target (or not); its Release
      // falls back to the project's Release (18.0). The project's Debug keeps
      // the template's 13.0.
      String targets({String? runnerDebug}) {
        String config(String id, String name, String? target) =>
            '\t\t$id /* $name */ = {\n'
            '\t\t\tbuildSettings = {\n'
            '${target == null ? '' : '\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = $target;\n'}'
            '\t\t\t};\n'
            '\t\t};\n';
        String list(String owner, List<(String, String)> configs) =>
            '\t\t${'F' * 24} /* Build configuration list for $owner */ = {\n'
            '\t\t\tbuildConfigurations = (\n'
            '${configs.map((c) => '\t\t\t\t${c.$1} /* ${c.$2} */,\n').join()}'
            '\t\t\t);\n'
            '\t\t};\n';
        final ids = ['1' * 24, '2' * 24, '3' * 24, '4' * 24];
        return '${config(ids[0], 'Debug', '13.0')}'
            '${config(ids[1], 'Release', '18.0')}'
            '${config(ids[2], 'Debug', runnerDebug)}'
            '${config(ids[3], 'Release', null)}'
            '${list('PBXProject "Runner"', [(ids[0], 'Debug'), (ids[1], 'Release')])}'
            '${list('PBXNativeTarget "Runner"', [(ids[2], 'Debug'), (ids[3], 'Release')])}';
      }

      const calendar = '''
{
  "ios": {
    "infoPlist": [
      {"key": "NSCalendarsFullAccessUsageDescription"},
      {"key": "NSCalendarsUsageDescription"}
    ]
  },
  "permissions": [
    {
      "getter": "calendar",
      "ios": {
        "require": [
          {"anyOf": ["NSCalendarsFullAccessUsageDescription"], "from": 17},
          {"anyOf": ["NSCalendarsUsageDescription"], "to": 16}
        ]
      }
    }
  ]
}
''';
      app = _App({'grant_calendar': calendar})
        ..write(
          'ios/Runner/Info.plist',
          _plist({'NSCalendarsFullAccessUsageDescription': 'To add events.'}),
        )
        ..write(
          'ios/Runner.xcodeproj/project.pbxproj',
          targets(runnerDebug: '17.0'),
        );
      var (code, out) = app.run();
      expect(code, 0, reason: out);
      expect(out, contains('i deployment target: iOS 17 (the Runner target)'));

      app.write('ios/Runner.xcodeproj/project.pbxproj', targets());
      (code, out) = app.run();
      expect(code, 1);
      expect(
        out,
        contains('add NSCalendarsUsageDescription (iOS 16 and earlier):'),
      );
    });
  });

  group('targetSdk', () {
    const health = '''
{
  "android": {
    "manifest": [
      {"name": "android.permission.BODY_SENSORS", "maxSdkVersion": 35, "maxSdkFromTargetSdk": 36}
    ]
  },
  "permissions": [
    {
      "getter": "health",
      "android": {
        "require": [
          {"anyOf": ["android.permission.BODY_SENSORS"], "to": 35, "toFromTargetSdk": 36}
        ]
      }
    }
  ]
}
''';
    const declared =
        '<uses-permission android:name="android.permission.BODY_SENSORS" android:maxSdkVersion="35" />';

    test('maxSdkVersion is enough for apps that target the newer version', () {
      app = _App({'grant_health': health})
        ..write('android/app/build.gradle.kts', 'targetSdk = 36\n')
        ..write(
          'android/app/src/main/AndroidManifest.xml',
          _manifest([declared]),
        );
      expect(app.run().$1, 0);
    });

    test('apps that target an older version need it on every version', () {
      app = _App({'grant_health': health})
        ..write('android/app/build.gradle.kts', 'targetSdk = 35\n')
        ..write(
          'android/app/src/main/AndroidManifest.xml',
          _manifest([declared]),
        );
      final (code, out) = app.run();
      expect(code, 1);
      expect(out, contains('remove maxSdkVersion'));
    });

    test('a commented-out setting is not read', () {
      app = _App({'grant_health': health})
        ..write(
          'android/app/build.gradle.kts',
          '// targetSdk = 36\n/* targetSdk = 36 */\ntargetSdk = 35\n',
        )
        ..write(
          'android/app/src/main/AndroidManifest.xml',
          _manifest([declared]),
        );
      expect(app.run().$1, 1);
    });

    test('a note when minSdk leaves nothing to check', () {
      app = _App({'grant_health': health})
        ..write('android/app/build.gradle.kts', 'minSdk = 36\ntargetSdk = 36\n')
        ..write('android/app/src/main/AndroidManifest.xml', _manifest([]));
      final (code, out) = app.run();
      expect(code, 0);
      expect(
        out,
        contains(
          'i grant.health: not checked: it needs it only up to API 35 '
          '(minSdk 36, targetSdk 36).',
        ),
      );
    });
  });

  group('grant_health data', () {
    final health = File('../grant_health/grant_setup.json').readAsStringSync();
    const bodySensors =
        '<uses-permission android:name="android.permission.BODY_SENSORS" />';
    const bodySensors35 =
        '<uses-permission android:name="android.permission.BODY_SENSORS" android:maxSdkVersion="35" />';
    const heartRate =
        '<uses-permission android:name="android.permission.health.READ_HEART_RATE" />';

    (int, String) run(String gradle, List<String> lines) {
      app = _App({'grant_health': health})
        ..write('lib/main.dart', 'void f() => grant.health.request();')
        ..write('android/app/build.gradle.kts', gradle)
        ..write('android/app/src/main/AndroidManifest.xml', _manifest(lines));
      return app.run();
    }

    test('targetSdk 35 with BODY_SENSORS only', () {
      expect(run('targetSdk = 35\n', [bodySensors]).$1, 0);
    });

    test('targetSdk 35 with the README lines needs the full BODY_SENSORS', () {
      final (code, out) = run('targetSdk = 35\n', [heartRate, bodySensors35]);
      expect(code, 0, reason: out);
    });

    test('targetSdk 35 with BODY_SENSORS up to 35 only', () {
      final (code, out) = run('targetSdk = 35\n', [bodySensors35]);
      expect(code, 1);
      expect(out, contains('remove maxSdkVersion'));
    });

    test('targetSdk 36 needs a health permission', () {
      final (code, out) = run('targetSdk = 36\n', [bodySensors35]);
      expect(code, 1);
      expect(
        out,
        contains('add android.permission.health.* (API 36 and later)'),
      );
    });

    test('targetSdk 36 with the README lines', () {
      expect(run('targetSdk = 36\n', [heartRate, bodySensors35]).$1, 0);
    });

    test('minSdk 34 and targetSdk 36 with a health permission only', () {
      expect(run('minSdk = 34\ntargetSdk = 36\n', [heartRate]).$1, 0);
    });

    test('suggests BODY_SENSORS without maxSdkVersion when it would fail', () {
      final (code, out) = run('targetSdk = 35\n', []);
      expect(code, 1);
      expect(out, contains('      $bodySensors'));
      expect(out, isNot(contains('android:maxSdkVersion="35"')));
    });

    test('reads targetSdk from defaultConfig, not lint', () {
      final (code, out) = run(
        'android {\n  lint { targetSdk = 33 }\n  defaultConfig {\n    targetSdk = 36\n  }\n}\n',
        [heartRate, bodySensors35],
      );
      expect(code, 0, reason: out);
    });

    test('an unknown targetSdk makes maxSdkVersion a note', () {
      final (code, out) = run('targetSdk = someValue\n', [
        heartRate,
        bodySensors35,
      ]);
      expect(code, 0, reason: out);
      expect(out, contains('could not read targetSdk'));
    });
  });

  test('a "/*" in a Gradle string does not hide the settings', () {
    app = _App({'grant_photos': _photosSetupWithRanges})
      ..write(
        'android/app/build.gradle.kts',
        'packaging { jniLibs.pickFirsts += "lib/*/libc++_shared.so" }\n'
            'minSdk = 33\n/* a comment */\n',
      )
      ..write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />',
        ]),
      );
    expect(app.run().$1, 0);
  });

  group('manifests', () {
    test("the app's maxSdkVersion wins over a plugin's", () {
      app =
          _App(
            {'grant_photos': _photosSetupWithRanges},
            plugins: {
              'a_plugin': _manifest([
                '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />',
              ]),
            },
          )..write(
            'android/app/src/main/AndroidManifest.xml',
            _manifest([
              '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />',
              '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="28" />',
            ]),
          );
      expect(app.run().$1, 1);
    });

    test('the widest declaration of several plugins counts', () {
      app =
          _App(
            {'grant_photos': _photosSetupWithRanges},
            plugins: {
              'a_plugin': _manifest([
                '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />',
              ]),
              'z_plugin': _manifest([
                '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="18" />',
              ]),
            },
          )..write(
            'android/app/src/main/AndroidManifest.xml',
            _manifest([
              '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />',
            ]),
          );
      expect(app.run().$1, 0);
    });

    test("a plugin's manifest counts, unless the app removes it", () {
      const plugin = '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.CAMERA" />
</manifest>
''';
      app = _App({'grant_camera': _cameraSetup}, plugins: {'scanner': plugin})
        ..write('android/app/src/main/AndroidManifest.xml', _manifest([]));
      expect(app.run().$1, 0);

      app.write(
        'android/app/src/main/AndroidManifest.xml',
        _manifest([
          '<uses-permission android:name="android.permission.CAMERA" tools:node="remove" />',
        ]),
      );
      expect(app.run().$1, 1);
    });

    test('reads single-quoted attributes', () {
      app = _App({'grant_camera': _cameraSetup})
        ..write(
          'android/app/src/main/AndroidManifest.xml',
          _manifest([
            "<uses-permission android:name='android.permission.CAMERA'/>",
          ]),
        );
      expect(app.run().$1, 0);
    });
  });

  group('plists', () {
    test('a key in a nested dictionary does not count', () {
      app = _App({'grant_camera': _cameraSetup})
        ..write('ios/Runner/Info.plist', '''
<plist version="1.0"><dict>
  <key>Other</key>
  <dict><key>NSCameraUsageDescription</key><string>x</string></dict>
</dict></plist>
''');
      expect(app.run().$1, 1);
    });

    test('reads CDATA and character references', () {
      app = _App({'grant_camera': _cameraSetup})
        ..write('ios/Runner/Info.plist', '''
<plist version="1.0"><dict>
  <key>NSCameraUsageDescription</key>
  <string><![CDATA[Scan <b>codes</b> &#38; more]]></string>
</dict></plist>
''');
      expect(app.run().$1, 0);
    });

    test('an entitlement set to false is missing', () {
      app = _App({'grant_siri': _siriSetup})
        ..write(
          'ios/Runner/Info.plist',
          _plist({'NSSiriUsageDescription': 'To run shortcuts.'}),
        )
        ..write(
          'ios/Runner.xcodeproj/project.pbxproj',
          '\t\t97C147051CF9000F007C117D /* Build configuration list for PBXNativeTarget "Runner" */ = {\n'
              '\t\t\tisa = XCConfigurationList;\n'
              '\t\t\tbuildConfigurations = (\n'
              '\t\t\t\t97C147061CF9000F007C117D /* Debug */,\n'
              '\t\t\t);\n'
              '\t\t};\n'
              '\t\t97C147061CF9000F007C117D /* Debug */ = {\r\n'
              '\t\t\tbuildSettings = {\r\n'
              '\t\t\t\tCODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;\r\n'
              '\t\t\t};\r\n'
              '\t\t};\r\n',
        )
        ..write(
          'ios/Runner/Runner.entitlements',
          '<plist><dict><key>com.apple.developer.siri</key><false/></dict></plist>',
        );
      final (code, out) = app.run();
      expect(code, 1);
      expect(out, contains('missing for Debug (Runner/Runner.entitlements)'));
    });
  });

  test('reads a quoted package name', () {
    app = _App({'grant_camera': _cameraSetup});
    File('${app.directory.path}/pubspec.yaml')
        .writeAsStringSync('name: "app"\n');
    expect(app.run().$1, 0);
  });

  test('a malformed setup file is reported, not thrown', () {
    app = _App({'grant_camera': '{"permissions": [{"ios": {}}]}'});
    final (code, out) = app.run();
    expect(code, 2);
    expect(out, contains('Could not read'));
  });

  test('the example app lacks only the Xcode capabilities', () {
    app = _App({});
    final out = StringBuffer();
    final code = runDoctor(Directory('../../example'), out: out);
    expect(code, 1, reason: '$out');
    final errors = out
        .toString()
        .split('\n')
        .where((l) => l.trimLeft().startsWith('✗'))
        .toList();
    expect(errors, hasLength(4), reason: '$out');
    expect(errors, everyElement(contains('capability')));
  });

  group('setup data and files it cannot trust', () {
    String setup({
      String getter = 'camera',
      String key = 'NSCameraUsageDescription',
      List<String>? array,
    }) => jsonEncode({
      'ios': {
        'infoPlist': [
          {'key': key, 'array': ?array},
        ],
      },
      'permissions': [
        {
          'getter': getter,
          'ios': {
            'require': [
              [key],
            ],
          },
        },
      ],
    });

    test('rejects a getter that is not an identifier', () {
      app = _App({'grant_camera': setup(getter: '(a+)+')})
        ..write('ios/Runner/Info.plist', _plist({}));
      final (code, out) = app.run();
      expect(code, 2);
      expect(out, contains('invalid getter'));
    });

    test('rejects an empty example array', () {
      app = _App({'grant_camera': setup(array: [])})
        ..write('ios/Runner/Info.plist', _plist({}));
      final (code, out) = app.run();
      expect(code, 2);
      expect(out, contains('empty "array"'));
    });

    test('prints no control characters', () {
      app = _App({'grant_camera': setup(key: 'Key\u001b[2J')})
        ..write('ios/Runner/Info.plist', _plist({}));
      final (code, out) = app.run();
      expect(code, 1);
      expect(out, isNot(contains('\u001b')));
      expect(out, contains('Key [2J'));
    });

    test('keeps a character reference that is not a character', () {
      app = _App({'grant_camera': setup()})
        ..write(
          'ios/Runner/Info.plist',
          '<plist version="1.0"><dict>'
              '<key>NSCameraUsageDescription</key><string>&#x110000;</string>'
              '</dict></plist>',
        );
      expect(app.run().$1, 0);
    });

    test('a plist nested too deeply counts as unreadable', () {
      app = _App({'grant_camera': setup()})
        ..write(
          'ios/Runner/Info.plist',
          '<plist><dict><key>NSCameraUsageDescription</key><string>x</string>'
              '<key>Deep</key>${'<array>' * 100000}${'</array>' * 100000}'
              '</dict></plist>',
        );
      final (code, out) = app.run();
      expect(code, isNot(0), reason: out);
    });
  });

  test('names grant packages too old to check', () {
    app =
        _App(
          {'grant_camera': _cameraSetup},
          old: {'grant_photos': '0.3.0', 'grant_location_gms': '0.3.1'},
        )..write(
          'ios/Runner/Info.plist',
          _plist({'NSCameraUsageDescription': 'To scan codes.'}),
        );
    final (code, out) = app.run();
    expect(code, 0, reason: out);
    expect(out, contains('i grant_photos 0.3.0: not checked.'));
    expect(out, isNot(contains('grant_location_gms')));
    expect(out, contains('Checked grant_camera.'));
  });

  test('only old grant packages: says so, not that none were found', () {
    app = _App({}, old: {'grant_camera': '0.2.0'});
    final (code, out) = app.run();
    expect(code, 0, reason: out);
    expect(out, contains('i grant_camera 0.2.0: not checked.'));
    expect(out, isNot(contains('No grant permission packages')));
  });
}
