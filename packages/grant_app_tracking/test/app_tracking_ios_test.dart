import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_app_tracking/grant_app_tracking.dart';
import 'package:grant_app_tracking/src/backend_native.dart';

void _answer(IosCallback done, int code) =>
    done.asFunction<void Function(int)>()(code);

/// Codes of GrantAppTrackingBridge.requestExpanded.
const _expanded = 100;
const _additionalInformation = 200;

const _options = AppTrackingRequestOptions(
  preferExpandedInterface: true,
  additionalInformation: true,
);

void main() {
  final permission = grant.appTracking;

  group('request without options', () {
    test('uses the usual prompt', () async {
      var expanded = 0;
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.notDetermined,
        request: (done) => _answer(done, IosCode.granted),
        requestExpanded: (_, done) {
          expanded++;
          _answer(done, _expanded + IosCode.granted);
        },
      );
      expect(
        await backend.request(permission, null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      expect(expanded, 0);
    });

    test('a denied status returns at once and needs the settings', () async {
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.denied,
        request: (_) => fail('asked'),
        requestExpanded: (_, _) => fail('asked'),
      );
      final result = await backend.request(permission, null);
      expect(
        result,
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.notShown,
        ),
      );
      expect(result.needsSettings, isTrue);
    });
  });

  test('options without a parameter set use the usual prompt', () async {
    final backend = iosAppTrackingPermissionBackend(
      readStatus: () => IosCode.notDetermined,
      request: (done) => _answer(done, IosCode.granted),
      requestExpanded: (_, _) => fail('the iOS 27.2 prompt'),
    );
    expect(
      await backend.request(permission, const AppTrackingRequestOptions()),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
  });

  group('request with options', () {
    for (final (options, bits) in [
      (const AppTrackingRequestOptions(preferExpandedInterface: true), 1),
      (const AppTrackingRequestOptions(additionalInformation: true), 2),
      (_options, 3),
    ]) {
      test('passes $options to the bridge as $bits', () async {
        int? passed;
        final backend = iosAppTrackingPermissionBackend(
          readStatus: () => IosCode.notDetermined,
          request: (_) => fail('the usual prompt'),
          requestExpanded: (options, done) {
            passed = options;
            _answer(done, _expanded + IosCode.denied);
          },
        );
        expect(
          await backend.request(permission, options),
          const RequestResult(
            PermissionStatus.denied,
            dialog: PromptDialog.shown,
          ),
        );
        expect(passed, bits);
      });
    }

    test('a tap on Additional Information is shown, not determined', () async {
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.notDetermined,
        requestExpanded: (_, done) => _answer(done, _additionalInformation),
      );
      final result = await backend.request(permission, _options);
      expect(
        result,
        const RequestResult(
          PermissionStatus.notDetermined,
          dialog: PromptDialog.shown,
        ),
      );
      expect(result.needsSettings, isFalse);
    });

    test('a prompt closed without an answer is not shown', () async {
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.notDetermined,
        requestExpanded: (_, done) =>
            _answer(done, _expanded + IosCode.notDetermined),
      );
      expect(
        await backend.request(permission, _options),
        const RequestResult(
          PermissionStatus.notDetermined,
          dialog: PromptDialog.notShown,
        ),
      );
    });

    test('iOS 27.2 and later are asked again after a denial', () async {
      var asked = 0;
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.denied,
        requestExpanded: (_, done) {
          asked++;
          _answer(done, _expanded + IosCode.granted);
        },
      );
      expect(
        await backend.request(permission, _options),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      expect(asked, 1);
    });

    test('a denial that stays on iOS 27.2 and later is unknown', () async {
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.denied,
        requestExpanded: (_, done) => _answer(done, _expanded + IosCode.denied),
      );
      final result = await backend.request(permission, _options);
      expect(
        result,
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.unknown,
        ),
      );
      expect(result.needsSettings, isFalse);
    });

    test('a denial before iOS 27.2 needs the settings', () async {
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.denied,
        requestExpanded: (_, done) => _answer(done, IosCode.denied),
      );
      final result = await backend.request(permission, _options);
      expect(
        result,
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.notShown,
        ),
      );
      expect(result.needsSettings, isTrue);
    });

    test('before iOS 27.2 a first request uses the usual prompt', () async {
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.notDetermined,
        requestExpanded: (_, done) => _answer(done, IosCode.granted),
      );
      expect(
        await backend.request(permission, _options),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
    });

    for (final (name, code) in [
      ('granted', IosCode.granted),
      ('restricted', IosCode.restricted),
    ]) {
      test('a $name status returns at once', () async {
        final backend = iosAppTrackingPermissionBackend(
          readStatus: () => code,
          requestExpanded: (_, _) => fail('asked'),
        );
        final result = await backend.request(permission, _options);
        expect(result.dialog, PromptDialog.notShown);
        expect(result.status, iosStatus(code));
      });
    }

    test('a missing Info.plist entry fails clearly', () {
      final backend = iosAppTrackingPermissionBackend(
        readStatus: () => IosCode.notDetermined,
        requestExpanded: (_, done) =>
            _answer(done, IosCode.missingUsageDescription),
      );
      expect(
        () => backend.request(permission, _options),
        throwsA(isA<GrantConfigurationException>()),
      );
    });
  });
}
