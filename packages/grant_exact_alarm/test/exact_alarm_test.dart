import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_exact_alarm/grant_exact_alarm.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.exactAlarm', () {
    expect(grant.exactAlarm.name, 'exactAlarm');
    expect(grant.exactAlarm, same(grant.exactAlarm));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.exactAlarm, PermissionStatus.denied);
    expect(await grant.exactAlarm.status(), PermissionStatus.denied);
    fake.onOpenSettings(grant.exactAlarm, PermissionStatus.granted);
    expect(await grant.exactAlarm.openSettings(), PermissionStatus.granted);
    expect(await grant.exactAlarm.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.exactAlarm.status(), PermissionStatus.unsupported);
  });
}
