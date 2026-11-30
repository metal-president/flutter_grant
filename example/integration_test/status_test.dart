import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';
import 'package:grant_example/main.dart';
import 'package:integration_test/integration_test.dart';

/// Permissions that exist on each platform; the others report unsupported.
const _ios = {
  'camera',
  'microphone',
  'photos',
  'photosAdd',
  'location',
  'locationAlways',
  'motion',
  'contacts',
  'calendar',
  'calendarWrite',
  'notifications',
  'bluetooth',
  'mediaLibrary',
  'health',
  'localNetwork',
  'reminders',
  'speech',
  'appTracking',
  'siri',
  'focusStatus',
  'homeKit',
};
const _android = {
  'camera',
  'microphone',
  'photos',
  'photosAdd',
  'location',
  'locationAlways',
  'motion',
  'contacts',
  'calendar',
  'calendarWrite',
  'notifications',
  'bluetooth',
  'mediaLibrary',
  'health',
  'localNetwork',
  'phone',
  'sms',
  'nearbyWifi',
  'exactAlarm',
  'overlay',
  'installPackages',
  'batteryOptimization',
  'allFiles',
  'notificationPolicy',
  'fullScreenIntent',
};

/// iOS permissions that need an Xcode capability, which the example does not
/// have (it would need a paid developer account): they throw a
/// GrantConfigurationException that says so.
const _iosCapabilities = {'siri', 'homeKit', 'health', 'focusStatus'};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Reads every status through the real native code, without showing any
  // dialog: checks the bindings, the manifest/Info.plist set-up of the
  // example and the platform split.
  for (final permission in permissions) {
    testWidgets('status of ${permission.name}', (tester) async {
      final supported = switch (defaultTargetPlatform) {
        TargetPlatform.iOS => _ios,
        TargetPlatform.android => _android,
        _ => const <String>{},
      };
      final PermissionStatus status;
      try {
        status = await permission.status();
      } on GrantConfigurationException {
        expect(defaultTargetPlatform, TargetPlatform.iOS);
        expect(_iosCapabilities, contains(permission.name));
        return;
      }
      if (supported.contains(permission.name)) {
        expect(status, isNot(PermissionStatus.unsupported));
      } else {
        expect(status, PermissionStatus.unsupported);
      }
      if (permission is ServiceStatusPermission) {
        await permission.serviceStatus();
      }
    });
  }
}
