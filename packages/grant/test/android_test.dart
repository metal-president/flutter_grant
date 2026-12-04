import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

final class _P extends RequestablePermission {
  const _P() : super('p');

  @override
  PermissionBackend createBackend() => const UnsupportedBackend();
}

const _p = _P();
const g = AndroidPermissionState.granted;
const n = AndroidPermissionState.notRequested;
const d = AndroidPermissionState.denied;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAndroidPlatform android;

  setUp(() => AndroidPermissions.platform = android = FakeAndroidPlatform());
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  group('decoding', () {
    test('states', () {
      expect(decodeAndroidStates(['a', 'b', 'c'], 'gnd'), {
        'a': g,
        'b': n,
        'c': d,
      });
    });

    test('request results', () {
      final (states, dialog) = decodeAndroidRequest(['a', 'b'], 'gd:s');
      expect(states, {'a': g, 'b': d});
      expect(dialog, PromptDialog.shown);
      expect(decodeAndroidRequest(['a'], 'd:n').$2, PromptDialog.notShown);
      expect(decodeAndroidRequest(['a'], 'd:u').$2, PromptDialog.unknown);
      expect(
        () => decodeAndroidRequest(['a'], 'e:No activity'),
        throwsA(
          isA<GrantException>().having(
            (e) => e.message,
            'message',
            'No activity',
          ),
        ),
      );
    });
  });

  group('AndroidPermissionBackend', () {
    final backend = AndroidPermissionBackend((v) => ['a', 'b']);

    test('evaluates states', () {
      expect(backend.evaluate({'a': g, 'b': g}), PermissionStatus.granted);
      expect(
        backend.evaluate({'a': g, 'b': n}),
        PermissionStatus.notDetermined,
      );
      expect(
        backend.evaluate({'a': d, 'b': n}),
        PermissionStatus.notDetermined,
      );
      expect(backend.evaluate({'a': g, 'b': d}), PermissionStatus.denied);
    });

    test('uses only the declared candidates', () async {
      android
        ..declared = {'b'}
        ..grantOnRequest = {'b'};
      expect(await backend.status(_p), PermissionStatus.notDetermined);
      expect(
        await backend.request(_p, null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.shown,
        ),
      );
      expect(android.requests, [
        ['b'],
      ]);
    });

    test('throws when no candidate is declared', () {
      expect(
        () => backend.status(_p),
        throwsA(
          isA<GrantConfigurationException>().having(
            (e) => e.message,
            'message',
            allOf(contains('android:name="a"'), contains('android:name="b"')),
          ),
        ),
      );
      expect(
        () => AndroidPermissionBackend((_) => ['x']).request(_p, null),
        throwsA(
          isA<GrantConfigurationException>().having(
            (e) => e.message,
            'message',
            contains('this permission'),
          ),
        ),
      );
    });

    test('is granted when the Android version needs no permission', () async {
      final none = AndroidPermissionBackend((v) => v.sdk >= 99 ? ['a'] : []);
      expect(await none.status(_p), PermissionStatus.granted);
      expect(
        await none.request(_p, null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.notShown,
        ),
      );
      expect(android.requests, isEmpty);
    });

    test('does not ask again when everything is granted', () async {
      android
        ..declared = {'a', 'b'}
        ..state.addAll({'a': g, 'b': g});
      expect(
        await backend.request(_p, null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.notShown,
        ),
      );
      expect(android.requests, isEmpty);
    });

    test('reports the dialog the platform reports', () async {
      android
        ..declared = {'a'}
        ..state['a'] = d
        ..dialog = PromptDialog.notShown;
      expect(
        await backend.request(_p, null),
        const RequestResult(
          PermissionStatus.denied,
          dialog: PromptDialog.notShown,
        ),
      );
    });

    test('service status', () async {
      expect(await backend.serviceStatus(_p), ServiceStatus.unsupported);
      final withService = AndroidPermissionBackend(
        (_) => ['a'],
        serviceStatusOf: () => ServiceStatus.disabled,
      );
      expect(await withService.serviceStatus(_p), ServiceStatus.disabled);
    });

    test('the version and manifest are read once', () {
      var reads = 0;
      AndroidPermissions.platform = _CountingPlatform(() => reads++)
        ..declared = {'a'};
      AndroidPermissions.version;
      AndroidPermissions.version;
      AndroidPermissions.declared;
      AndroidPermissions.declared;
      expect(reads, 2);
      expect(AndroidPermissions.states(const []), isEmpty);
    });

    test('an empty manifest or missing context is read again', () {
      final platform = FakeAndroidPlatform(version: (sdk: 36, targetSdk: 0));
      AndroidPermissions.platform = platform;
      expect(AndroidPermissions.declared, isEmpty);
      expect(AndroidPermissions.version.targetSdk, 0);
      platform
        ..declared = {'a'}
        ..version = (sdk: 36, targetSdk: 36);
      expect(AndroidPermissions.declared, {'a'});
      expect(AndroidPermissions.version.targetSdk, 36);
    });
  });

  group('AndroidSettingsBackend', () {
    var allowed = false;
    final backend = AndroidSettingsBackend(
      granted: () => allowed,
      action: 'android.settings.X',
      declaration: const ['p1', 'p2'],
    );

    setUp(() => allowed = false);

    test('needs one of the declarations', () async {
      expect(
        () => backend.status(_p),
        throwsA(
          isA<GrantConfigurationException>().having(
            (e) => e.message,
            'message',
            contains('android:name="p1"/> or <uses-permission'),
          ),
        ),
      );
      AndroidPermissions.platform = FakeAndroidPlatform(declared: {'p2'});
      expect(await backend.status(_p), PermissionStatus.denied);
    });

    test('opens the screen and reads the state on return', () async {
      android
        ..declared = {'p1'}
        ..onOpen = (_) => allowed = true;
      expect(await backend.openSettings(_p, null), PermissionStatus.granted);
      expect(android.opened, ['android.settings.X+package']);
    });

    test('does not open the screen when already granted', () async {
      android.declared = {'p1'};
      allowed = true;
      expect(await backend.openSettings(_p, null), PermissionStatus.granted);
      expect(android.opened, isEmpty);
    });

    test('returns the state when the screen cannot open', () async {
      android
        ..declared = {'p1'}
        ..canOpen = false;
      expect(await backend.openSettings(_p, null), PermissionStatus.denied);
    });

    test('falls back to the app page when the screen cannot open', () async {
      android
        ..declared = {'p1'}
        ..canOpen = false
        ..canOpenAppPage = true
        ..onOpen = (_) => allowed = true;
      expect(await backend.openSettings(_p, null), PermissionStatus.granted);
      expect(
        android.opened.last,
        'android.settings.APPLICATION_DETAILS_SETTINGS+package',
      );
    });

    test('is granted when the Android version needs nothing', () async {
      final old = AndroidSettingsBackend(
        granted: () => null,
        action: 'a',
        declaration: const ['p1'],
        withPackage: false,
      );
      expect(await old.status(_p), PermissionStatus.granted);
      expect(await old.openSettings(_p, null), PermissionStatus.granted);
    });

    test('an empty declaration needs nothing', () async {
      final free = AndroidSettingsBackend(
        granted: () => false,
        action: 'a',
        declaration: const [],
        withPackage: false,
      );
      expect(await free.status(_p), PermissionStatus.denied);
      await free.openSettings(_p, null);
      expect(android.opened, ['a']);
    });
  });
}

class _CountingPlatform extends FakeAndroidPlatform {
  _CountingPlatform(this.onRead);

  final void Function() onRead;

  @override
  AndroidVersion get version {
    onRead();
    return super.version;
  }

  @override
  Set<String> get declared {
    onRead();
    return super.declared;
  }
}
