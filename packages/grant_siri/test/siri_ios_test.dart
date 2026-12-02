import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_siri/grant_siri.dart';
import 'package:grant_siri/src/backend_native.dart';

void Function(IosCallback) _answer(int code) =>
    (done) => done.asFunction<void Function(int)>()(code);

final _missingCapability = throwsA(
  isA<GrantConfigurationException>().having(
    (e) => e.message,
    'message',
    contains('Siri'),
  ),
);

void main() {
  test('status() throws without the Siri capability', () {
    final backend = iosSiriPermissionBackend(
      readStatus: () => IosCode.missingCapability,
    );
    expect(backend.status(grant.siri), _missingCapability);
  });

  test('request() throws without the Siri capability', () {
    final backend = iosSiriPermissionBackend(
      readStatus: () => IosCode.notDetermined,
      request: _answer(IosCode.missingCapability),
    );
    expect(backend.request(grant.siri, null), _missingCapability);
  });

  test('asks while not determined', () async {
    final backend = iosSiriPermissionBackend(
      readStatus: () => IosCode.notDetermined,
      request: _answer(IosCode.granted),
    );
    expect(
      await backend.request(grant.siri, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
  });
}
