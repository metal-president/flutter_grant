import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

final class _P extends RequestablePermission with ServiceStatusPermission {
  const _P() : super('p');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

/// Calls the C callback the way a Swift bridge would.
void Function(IosCallback) _answer(int code) =>
    (done) => done.asFunction<void Function(int)>()(code);

void main() {
  test('status codes', () {
    expect(iosStatus(0), PermissionStatus.notDetermined);
    expect(iosStatus(1), PermissionStatus.granted);
    expect(iosStatus(2), PermissionStatus.denied);
    expect(iosStatus(3), PermissionStatus.restricted);
    expect(iosStatus(4), PermissionStatus.limited);
    expect(iosStatus(5), PermissionStatus.provisional);
    expect(iosStatus(6), PermissionStatus.unsupported);
    expect(iosStatus(99), PermissionStatus.unsupported);
  });

  test('service codes', () {
    expect(iosServiceStatus(0), ServiceStatus.enabled);
    expect(iosServiceStatus(1), ServiceStatus.disabled);
    expect(iosServiceStatus(2), ServiceStatus.notAvailable);
    expect(iosServiceStatus(3), ServiceStatus.unknown);
    expect(iosServiceStatus(9), ServiceStatus.unsupported);
  });

  test('a dialog is shown from not determined or when the status changes', () {
    const n = PermissionStatus.notDetermined;
    const g = PermissionStatus.granted;
    const l = PermissionStatus.limited;
    expect(iosDialog(n, g), PromptDialog.shown);
    // Still not determined: iOS showed nothing (for example while inactive).
    expect(iosDialog(n, n), PromptDialog.notShown);
    expect(iosDialog(l, g), PromptDialog.shown);
    expect(iosDialog(l, l), PromptDialog.notShown);
  });

  test('error codes throw', () {
    expect(
      () => checkIosCode(-1, 'NSCameraUsageDescription'),
      throwsA(
        isA<GrantConfigurationException>().having(
          (e) => e.message,
          'message',
          contains('NSCameraUsageDescription'),
        ),
      ),
    );
    expect(() => checkIosCode(-2, ''), throwsA(isA<GrantException>()));
    expect(
      () => checkIosCode(-4, '', capability: 'HomeKit'),
      throwsA(
        isA<GrantConfigurationException>().having(
          (e) => e.message,
          'message',
          contains('HomeKit'),
        ),
      ),
    );
    checkIosCode(1, '');
  });

  test('iosCall completes with the code passed to the callback', () async {
    expect(await iosCall(_answer(5)), 5);
  });

  group('IosPermissionBackend', () {
    test('asks only while not determined', () async {
      var asked = 0;
      final backend = IosPermissionBackend(
        readStatus: () => 2,
        startRequest: (done) {
          asked++;
          _answer(1)(done);
        },
        usageDescription: 'Key',
      );
      expect(
        await backend.request(const _P(), null),
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.notShown,
        ),
      );
      expect(asked, 0);
    });

    test('reports the new status with a dialog', () async {
      final backend = IosPermissionBackend(
        readStatus: () => 0,
        startRequest: _answer(1),
        usageDescription: 'Key',
      );
      expect(
        await backend.request(const _P(), null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
    });

    test('a missing usage description throws', () async {
      final backend = IosPermissionBackend(
        readStatus: () => 0,
        startRequest: _answer(-1),
        usageDescription: 'NSFooUsageDescription',
      );
      expect(
        backend.request(const _P(), null),
        throwsA(isA<GrantConfigurationException>()),
      );
    });

    test('canPrompt widens the states that ask', () async {
      final backend = IosPermissionBackend(
        readStatus: () => 4,
        startRequest: _answer(4),
        usageDescription: 'Key',
        canPrompt: (_) => true,
      );
      expect(
        await backend.request(const _P(), null),
        const RequestResult(
          PermissionStatus.limited,
          dialog: PromptDialog.notShown,
        ),
      );
    });

    test('service status', () async {
      final none = IosPermissionBackend(
        readStatus: () => 1,
        startRequest: _answer(1),
        usageDescription: 'Key',
      );
      expect(await none.serviceStatus(const _P()), ServiceStatus.unsupported);
      final some = IosPermissionBackend(
        readStatus: () => 1,
        startRequest: _answer(1),
        usageDescription: 'Key',
        readServiceStatus: () async => ServiceStatus.disabled,
      );
      expect(await some.serviceStatus(const _P()), ServiceStatus.disabled);
    });
  });
}
