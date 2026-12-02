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

  test('keeping "while in use" reads as denied', () async {
    final backend = IosLocationAlwaysBackend(
      readStatus: () => 0,
      request: _answer(102),
    );
    final result = await backend.request(grant.locationAlways, null);
    expect(
      result,
      const RequestResult(PermissionStatus.denied, dialog: PromptDialog.shown),
    );
    expect(result.needsSettings, isFalse);
  });

  test('cannot tell whether the "allow always" dialog shows', () async {
    final backend = IosLocationAlwaysBackend(
      readStatus: () => 0,
      request: _answer(202),
    );
    final result = await backend.request(grant.locationAlways, null);
    expect(
      result,
      const RequestResult(
        PermissionStatus.denied,
        dialog: PromptDialog.unknown,
      ),
    );
    expect(result.needsSettings, isFalse);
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

  test('no dialog after the app asked before', () async {
    final backend = IosLocationAlwaysBackend(
      readStatus: () => 0,
      request: _answer(2),
    );
    final result = await backend.request(grant.locationAlways, null);
    expect(
      result,
      const RequestResult(
        PermissionStatus.denied,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(result.needsSettings, isTrue);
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
