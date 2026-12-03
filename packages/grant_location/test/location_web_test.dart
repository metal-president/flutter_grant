import 'package:flutter_test/flutter_test.dart';
import 'package:grant_location/grant_location.dart';
import 'package:grant_location/src/web_status.dart';

/// The status of the Permissions API, or null when the browser cannot tell.
Future<PermissionStatus?> Function() _reads(PermissionStatus? status) =>
    () async => status;

void main() {
  group('the status after the browser asked for the position', () {
    test('is granted when the position came', () async {
      expect(
        await statusAfterAsking(null, () async => fail('not read')),
        PermissionStatus.granted,
      );
    });

    test('is granted after the errors that come once allowed', () async {
      for (final code in [2, 3]) {
        expect(
          await statusAfterAsking(code, () async => fail('not read')),
          PermissionStatus.granted,
        );
      }
    });

    test('follows the Permissions API after PERMISSION_DENIED', () async {
      // A closed prompt: the browser can ask again.
      expect(
        await statusAfterAsking(1, _reads(PermissionStatus.notDetermined)),
        PermissionStatus.notDetermined,
      );
      expect(
        await statusAfterAsking(1, _reads(PermissionStatus.denied)),
        PermissionStatus.denied,
      );
    });

    test('is denied when the browser cannot tell', () async {
      expect(await statusAfterAsking(1, _reads(null)), PermissionStatus.denied);
    });
  });
}
