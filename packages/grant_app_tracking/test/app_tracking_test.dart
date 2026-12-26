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

  test('request passes its options to the backend', () async {
    fake.onRequest(
      grant.appTracking,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    await grant.appTracking.request();
    await grant.appTracking.request(preferExpandedInterface: true);
    await grant.appTracking.request(additionalInformation: true);
    expect(
      fake.calls
          .where((c) => c.method == 'request')
          .map((c) => c.options)
          .toList(),
      const [
        AppTrackingRequestOptions(),
        AppTrackingRequestOptions(preferExpandedInterface: true),
        AppTrackingRequestOptions(additionalInformation: true),
      ],
    );
  });

  test('requests at the same time ask once', () async {
    fake.onRequest(
      grant.appTracking,
      const RequestResult(PermissionStatus.denied, dialog: PromptDialog.shown),
    );
    await Future.wait([
      grant.appTracking.request(),
      grant.appTracking.request(),
      grant.appTracking.request(additionalInformation: true),
      grant.appTracking.request(additionalInformation: true),
    ]);
    expect(fake.calls.map((c) => c.options), const [
      AppTrackingRequestOptions(),
      AppTrackingRequestOptions(additionalInformation: true),
    ]);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.appTracking.status(), PermissionStatus.unsupported);
  });
}
