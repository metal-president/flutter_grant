import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_notifications/grant_notifications.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.notifications', () {
    expect(grant.notifications.name, 'notifications');
    expect(grant.notifications, same(grant.notifications));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.notifications, PermissionStatus.denied);
    expect(await grant.notifications.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.notifications,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.notifications.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.notifications.status(), PermissionStatus.granted);
  });

  test('request passes the notification options', () async {
    fake.onRequestWith(
      grant.notifications,
      (options) => RequestResult(
        (options! as NotificationRequestOptions).provisional
            ? PermissionStatus.provisional
            : PermissionStatus.granted,
        dialog: PromptDialog.notShown,
      ),
    );
    final result = await grant.notifications.request(provisional: true);
    expect(result.status, PermissionStatus.provisional);
    expect(
      fake.calls.last.options,
      const NotificationRequestOptions(provisional: true),
    );
    expect(result.status.isUsable, isTrue);
  });

  test('requests at the same time ask once', () async {
    fake.onRequest(
      grant.notifications,
      const RequestResult(PermissionStatus.denied, dialog: PromptDialog.shown),
    );
    await Future.wait([
      grant.notifications.request(),
      grant.notifications.request(),
      grant.notifications.request(provisional: true),
      grant.notifications.request(provisional: true),
    ]);
    expect(fake.calls.map((c) => c.options), const [
      NotificationRequestOptions(),
      NotificationRequestOptions(provisional: true),
    ]);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.notifications.status(), PermissionStatus.unsupported);
  });
}
