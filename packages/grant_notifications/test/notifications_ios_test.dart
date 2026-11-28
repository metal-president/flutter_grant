import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_notifications/grant_notifications.dart';
import 'package:grant_notifications/src/backend_native.dart';

void Function(IosCallback) _status(int code) =>
    (done) => done.asFunction<void Function(int)>()(code);

void main() {
  late List<int> asked;
  IosNotificationsBackend backend(int status, {int answer = 1}) =>
      IosNotificationsBackend(
        readStatus: _status(status),
        ask: (options, done) {
          asked.add(options);
          done.asFunction<void Function(int)>()(answer);
        },
      );

  setUp(() => asked = []);

  test('asks with the options as bits', () async {
    final result = await backend(0).request(
      grant.notifications,
      const NotificationRequestOptions(badge: false),
    );
    expect(
      result,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(asked, [1 | 4]);
  });

  test('a provisional request shows no dialog', () async {
    final result = await backend(0, answer: 5).request(
      grant.notifications,
      const NotificationRequestOptions(provisional: true),
    );
    expect(
      result,
      const RequestResult(
        PermissionStatus.provisional,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(asked, [1 | 2 | 4 | 8]);
  });

  test('a normal request after provisional asks again', () async {
    final result = await backend(5).request(grant.notifications, null);
    expect(
      result,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(asked, hasLength(1));
  });

  test('a provisional request after provisional does not ask', () async {
    final result = await backend(5).request(
      grant.notifications,
      const NotificationRequestOptions(provisional: true),
    );
    expect(
      result,
      const RequestResult(
        PermissionStatus.provisional,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(asked, isEmpty);
  });

  test('a decided status does not ask', () async {
    expect(
      await backend(2).request(grant.notifications, null),
      const RequestResult(
        PermissionStatus.denied,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(asked, isEmpty);
  });

  test('a failed request throws', () {
    expect(
      backend(0, answer: -2).request(grant.notifications, null),
      throwsA(isA<GrantException>()),
    );
  });

  test('status', () async {
    expect(
      await backend(5).status(grant.notifications),
      PermissionStatus.provisional,
    );
  });

  test('options compare by value', () {
    expect(
      const NotificationRequestOptions(sound: false),
      const NotificationRequestOptions(sound: false),
    );
    expect(
      const NotificationRequestOptions().toString(),
      contains('provisional: false'),
    );
  });
}
