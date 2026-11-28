import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_app_tracking/grant_app_tracking.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.appTracking', () {
    expect(grant.appTracking.name, 'appTracking');
    expect(grant.appTracking, same(grant.appTracking));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.appTracking, PermissionStatus.denied);
    expect(await grant.appTracking.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.appTracking,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.appTracking.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.appTracking.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.appTracking.status(), PermissionStatus.unsupported);
  });
}
