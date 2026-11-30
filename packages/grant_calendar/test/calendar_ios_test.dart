import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_calendar/grant_calendar.dart';
import 'package:grant_calendar/src/backend_native.dart';

void Function(IosCallback) _answer(int code) =>
    (done) => done.asFunction<void Function(int)>()(code);

void main() {
  test('write-only access can be raised to full access', () async {
    final backend = iosCalendarPermissionBackend(
      readStatus: () => IosCode.limited,
      request: _answer(IosCode.granted),
    );
    expect(
      await backend.request(grant.calendar, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
  });

  test('a decided status does not ask', () async {
    var asked = false;
    final backend = iosCalendarPermissionBackend(
      readStatus: () => IosCode.denied,
      request: (_) => asked = true,
    );
    expect(
      await backend.request(grant.calendar, null),
      const RequestResult(
        PermissionStatus.denied,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(asked, isFalse);
  });
}
