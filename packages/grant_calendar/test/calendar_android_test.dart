import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_calendar/grant_calendar.dart';
import 'package:grant_calendar/src/backend_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 36 (target 36) asks for the declared permissions', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 36, targetSdk: 36),
            declared: {
              'android.permission.READ_CALENDAR',
              'android.permission.WRITE_CALENDAR',
            },
          )
          ..grantOnRequest = {
            'android.permission.READ_CALENDAR',
            'android.permission.WRITE_CALENDAR',
          };
    AndroidPermissions.platform = android;
    final backend = androidCalendarPermissionBackend();
    expect(
      await backend.status(grant.calendar),
      PermissionStatus.notDetermined,
    );
    expect(
      await backend.request(grant.calendar, null),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(android.requests.single, [
      'android.permission.READ_CALENDAR',
      'android.permission.WRITE_CALENDAR',
    ]);
    expect(await backend.status(grant.calendar), PermissionStatus.granted);
  });

  test('Android 36 (target 36) without a declaration fails clearly', () {
    AndroidPermissions.platform = FakeAndroidPlatform(
      version: (sdk: 36, targetSdk: 36),
    );
    expect(
      () => androidCalendarPermissionBackend().status(grant.calendar),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
