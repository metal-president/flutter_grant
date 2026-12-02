import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_location_always/grant_location_always.dart';
import 'package:grant_location_always/src/backend_native.dart';

void Function(IosCallback) _answer(int code) =>
    (done) => done.asFunction<void Function(int)>()(code);

void main() {
  test(
    'choosing "while in use" shows a dialog but stays not determined',
    () async {
      final backend = IosLocationAlwaysBackend(
        readStatus: () => 0,
        request: _answer(100),
      );
      expect(
        await backend.request(grant.locationAlways, null),
        const RequestResult(
          PermissionStatus.notDetermined,
          dialog: PromptDialog.shown,
        ),
      );
    },
  );

  test('allowing always', () async {
    final backend = IosLocationAlwaysBackend(
      readStatus: () => 0,
      request: _answer(101),
    );
    expect(
      await backend.request(grant.locationAlways, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
  });

  test('cannot tell whether the "allow always" dialog shows', () async {
    final backend = IosLocationAlwaysBackend(
      readStatus: () => 0,
      request: _answer(200),
    );
    expect(
      await backend.request(grant.locationAlways, null),
      const RequestResult(
        PermissionStatus.notDetermined,
        dialog: PromptDialog.unknown,
      ),
    );
  });

  test('no dialog', () async {
    final backend = IosLocationAlwaysBackend(
      readStatus: () => 0,
      request: _answer(0),
    );
    expect(
      (await backend.request(grant.locationAlways, null)).dialog,
      PromptDialog.notShown,
    );
  });

  test('a decided status does not ask', () async {
    var asked = false;
    final backend = IosLocationAlwaysBackend(
      readStatus: () => 2,
      request: (done) => asked = true,
    );
    expect(
      (await backend.request(grant.locationAlways, null)).status,
      PermissionStatus.denied,
    );
    expect(asked, isFalse);
  });

  test('a missing usage description throws', () {
    final backend = IosLocationAlwaysBackend(
      readStatus: () => 0,
      request: _answer(-1),
    );
    expect(
      backend.request(grant.locationAlways, null),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
