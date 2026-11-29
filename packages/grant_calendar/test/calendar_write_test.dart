import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/testing.dart';
import 'package:grant_calendar/grant_calendar.dart';
import 'package:grant_calendar/src/backend_native.dart';

const _write = 'android.permission.WRITE_CALENDAR';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('is grant.calendarWrite, apart from grant.calendar', () {
    expect(grant.calendarWrite.name, 'calendarWrite');
    expect(grant.calendarWrite.name, isNot(grant.calendar.name));
  });

  test('Android asks for WRITE_CALENDAR only', () async {
    final android = FakeAndroidPlatform(declared: {_write})
      ..grantOnRequest = {_write};
    AndroidPermissions.platform = android;
    final result = await androidCalendarWritePermissionBackend().request(
      grant.calendarWrite,
      null,
    );
    expect(result.status, PermissionStatus.granted);
    expect(android.requests.single, [_write]);
  });

  test('Android without the declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform();
    expect(
      () => androidCalendarWritePermissionBackend().status(grant.calendarWrite),
      throwsA(isA<GrantConfigurationException>()),
    );
  });

  test('goes through the fake on its own', () async {
    final fake = FakeGrant()
      ..setStatus(grant.calendarWrite, PermissionStatus.granted)
      ..setStatus(grant.calendar, PermissionStatus.notDetermined);
    GrantTesting.install(fake);
    addTearDown(GrantTesting.reset);
    expect(await grant.calendarWrite.status(), PermissionStatus.granted);
    expect(await grant.calendar.status(), PermissionStatus.notDetermined);
  });

  test('is unsupported off iOS and Android', () async {
    expect(await grant.calendarWrite.status(), PermissionStatus.unsupported);
  });
}
