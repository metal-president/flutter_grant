import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_homekit/grant_homekit.dart';
import 'package:grant_homekit/src/backend_native.dart';

void Function(IosCallback) _answer(int code) =>
    (done) => done.asFunction<void Function(int)>()(code);

final _missingCapability = throwsA(
  isA<GrantConfigurationException>().having(
    (e) => e.message,
    'message',
    contains('HomeKit'),
  ),
);

void main() {
  test('status() throws without the HomeKit capability', () {
    final backend = iosHomeKitPermissionBackend(
      readStatus: _answer(IosCode.missingCapability),
    );
    expect(backend.status(grant.homeKit), _missingCapability);
  });

  test('request() throws without the HomeKit capability', () {
    final backend = iosHomeKitPermissionBackend(
      readStatus: _answer(IosCode.notDetermined),
      request: _answer(IosCode.missingCapability),
    );
    expect(backend.request(grant.homeKit, null), _missingCapability);
  });

  test('asks while not determined', () async {
    final backend = iosHomeKitPermissionBackend(
      readStatus: _answer(IosCode.notDetermined),
      request: _answer(IosCode.granted),
    );
    expect(
      await backend.request(grant.homeKit, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
  });
}
