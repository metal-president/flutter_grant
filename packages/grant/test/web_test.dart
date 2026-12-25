@TestOn('browser')
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';
import 'package:grant/testing.dart';

final class _P extends RequestablePermission {
  const _P() : super('p');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

/// A browser whose prompt the user ignores: its requests never end.
final class _IgnoredPrompt extends FakeGrant {
  @override
  Future<RequestResult> request(Permission permission, Object? options) {
    super.request(permission, options).ignore();
    return Completer<RequestResult>().future;
  }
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

  test('a prompt that the user ignores does not block the next call', () async {
    const p = _P();
    final fake = _IgnoredPrompt()
      ..setStatus(p, PermissionStatus.notDetermined)
      ..onRequest(p, const RequestResult(PermissionStatus.notDetermined));
    GrantTesting.install(fake);
    addTearDown(GrantTesting.reset);

    p.request().ignore();
    p.request().ignore();
    expect(fake.requestCount(p), 2);

    var explained = 0;
    Future<bool> explain(ExplainReason _) async {
      explained++;
      return true;
    }

    // At the same time, the explanation shows once.
    p.ensure(explain: explain).ignore();
    p.ensure(explain: explain).ignore();
    await pumpEventQueue();
    expect(explained, 1);
    expect(fake.requestCount(p), 3);

    // The browser never answered: a later call starts over.
    p.ensure(explain: explain).ignore();
    await pumpEventQueue();
    expect(explained, 2);
    expect(fake.requestCount(p), 4);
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

    test('statusChanges reads the state again on each change event', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      var state = PermissionStatus.notDetermined;
      final events = StreamController<void>.broadcast();
      final backend = WebPermissionBackend(
        readStatus: () async => state,
        ask: () async => state,
        changes: () => events.stream,
      );
      final seen = <PermissionStatus>[];
      final subscription = backend.statusChanges(const _P()).listen(seen.add);
      await Future<void>.delayed(Duration.zero);
      state = PermissionStatus.granted;
      events.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(seen, [PermissionStatus.granted]);
      await subscription.cancel();
      expect(events.hasListener, isFalse);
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

  group('webPermissionChanges', () {
    test('listens to a known name and stops', () async {
      final subscription = webPermissionChanges('geolocation').listen((_) {});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await subscription.cancel();
    });

    test('has no events for an unknown name', () async {
      var events = 0;
      final subscription = webPermissionChanges('no-such-permission')
          .listen((_) => events++);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await subscription.cancel();
      expect(events, 0);
    });
  });

  test('openAppSettings is not available', () async {
    expect(await grant.openAppSettings(), isFalse);
  });
}
