@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';

final class _P extends RequestablePermission {
  const _P() : super('p');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

void main() {
  test('browser states', () {
    expect(webPermissionState('granted'), PermissionStatus.granted);
    expect(webPermissionState('denied'), PermissionStatus.denied);
    expect(webPermissionState('prompt'), PermissionStatus.notDetermined);
    expect(webPermissionState('default'), PermissionStatus.notDetermined);
  });

  test('the test page is a secure context', () {
    expect(isSecureContext, isTrue);
  });

  group('WebPermissionBackend', () {
    test('a decided state is returned without asking', () async {
      var asked = false;
      final backend = WebPermissionBackend(
        readStatus: () async => PermissionStatus.denied,
        ask: () async {
          asked = true;
          return PermissionStatus.granted;
        },
      );
      expect(
        await backend.request(const _P(), null),
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.notShown,
        ),
      );
      expect(asked, isFalse);
    });

    test('otherwise it asks, and cannot tell about the prompt', () async {
      final backend = WebPermissionBackend(
        readStatus: () async => null,
        ask: () async => PermissionStatus.granted,
      );
      expect(await backend.status(const _P()), PermissionStatus.notDetermined);
      expect(
        await backend.request(const _P(), null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.unknown,
        ),
      );
    });

    test('unsupported features are not asked for', () async {
      final backend = WebPermissionBackend(
        readStatus: () async => PermissionStatus.unsupported,
        ask: () async => PermissionStatus.granted,
      );
      expect(
        (await backend.request(const _P(), null)).status,
        PermissionStatus.unsupported,
      );
    });
  });

  test('the Permissions API answers or returns null', () async {
    final status = await queryPermission('no-such-permission');
    expect(status, isNull);
  });

  test('openAppSettings is not available', () async {
    expect(await grant.openAppSettings(), isFalse);
  });
}
