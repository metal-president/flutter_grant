@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';
import 'package:grant_camera/grant_camera.dart';
import 'package:grant_location/grant_location.dart';
import 'package:grant_microphone/grant_microphone.dart';
import 'package:grant_motion/grant_motion.dart';
import 'package:grant_notifications/grant_notifications.dart';

/// The web backend of [permission].
WebPermissionBackend _backendOf(Permission permission) =>
    GrantRegistry.backendFor(permission) as WebPermissionBackend;

void main() {
  test('statusChanges follows the Permissions API where it can', () {
    for (final permission in [
      grant.camera,
      grant.microphone,
      grant.location,
      grant.notifications,
    ]) {
      expect(_backendOf(permission).changes, isNotNull, reason: '$permission');
    }
  });

  test('motion has no Permissions API name to follow', () {
    expect(_backendOf(grant.motion).changes, isNull);
  });
}
