import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_health/grant_health.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.health', () {
    expect(grant.health.name, 'health');
    expect(grant.health, same(grant.health));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.health, PermissionStatus.denied);
    expect(await grant.health.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.health,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.health.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.health.status(), PermissionStatus.granted);
  });

  test('service status goes through the installed backend', () async {
    fake.setServiceStatus(grant.health, ServiceStatus.disabled);
    expect(await grant.health.serviceStatus(), ServiceStatus.disabled);
  });

  test('withIosTypes keeps the permission and its types', () async {
    final steps = grant.health.withIosTypes(
      read: {'HKQuantityTypeIdentifierStepCount'},
    );
    expect(steps.name, 'health');
    expect(steps.iosRead, {'HKQuantityTypeIdentifierStepCount'});
    expect(steps.iosWrite, isEmpty);
    fake.setStatus(steps, PermissionStatus.granted);
    expect(await grant.health.status(), PermissionStatus.granted);
  });

  test(
    'requests at the same time are shared only for the same types',
    () async {
      fake.onRequest(
        grant.health,
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      HealthPermission steps() =>
          grant.health.withIosTypes(read: {'steps', 'heart'}, write: {'steps'});
      final reordered = grant.health.withIosTypes(
        read: {'heart', 'steps'},
        write: {'steps'},
      );
      expect(steps(), reordered);
      expect(steps().hashCode, reordered.hashCode);
      await Future.wait([
        steps().request(),
        steps().request(),
        reordered.request(),
        grant.health.withIosTypes(read: {'steps'}).request(),
        grant.health.withIosTypes(write: {'steps'}).request(),
      ]);
      expect(fake.requestCount(grant.health), 3);
    },
  );

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.health.status(), PermissionStatus.unsupported);
  });
}
