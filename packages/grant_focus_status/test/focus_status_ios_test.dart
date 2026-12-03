import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_focus_status/grant_focus_status.dart';
import 'package:grant_focus_status/src/backend_native.dart';

void Function(IosCallback) _answer(int code) =>
    (done) => done.asFunction<void Function(int)>()(code);

final _missingCapability = throwsA(
  isA<GrantConfigurationException>().having(
    (e) => e.message,
    'message',
    contains('Communication Notifications'),
  ),
);

void main() {
  test(
    'status() throws without the Communication Notifications capability',
    () {
      final backend = iosFocusStatusPermissionBackend(
        readStatus: () => IosCode.missingCapability,
      );
      expect(backend.status(grant.focusStatus), _missingCapability);
    },
  );

  test(
    'request() throws without the Communication Notifications capability',
    () {
      final backend = iosFocusStatusPermissionBackend(
        readStatus: () => IosCode.notDetermined,
        request: _answer(IosCode.missingCapability),
      );
      expect(backend.request(grant.focusStatus, null), _missingCapability);
    },
  );

  test('asks while not determined', () async {
    final backend = iosFocusStatusPermissionBackend(
      readStatus: () => IosCode.notDetermined,
      request: _answer(IosCode.granted),
    );
    expect(
      await backend.request(grant.focusStatus, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
  });
}
