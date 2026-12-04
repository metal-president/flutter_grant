import 'dart:async';

import 'package:jni/jni.dart';

import '../backend.dart';
import '../changes.dart';
import '../lifecycle.dart';
import '../permission.dart';
import '../types.dart';
import 'android_bindings.g.dart';
import 'engine.dart';

/// The Android version of the device and the app's target.
typedef AndroidVersion = ({int sdk, int targetSdk});

/// The state of one runtime permission.
enum AndroidPermissionState {
  /// Granted.
  granted,

  /// Denied, never requested by this app: the dialog can be shown.
  notRequested,

  /// Denied after a request.
  denied,
}

/// The device calls behind [AndroidPermissions]. Tests replace it with
/// [AndroidPermissions.platform] to run the backends without a device.
abstract class AndroidPlatform {
  /// Creates the platform.
  const AndroidPlatform();

  /// The device's Android version and the app's target SDK.
  AndroidVersion get version;

  /// The permissions in the app's merged manifest.
  Set<String> get declared;

  /// The state of each of [permissions].
  Map<String, AndroidPermissionState> states(List<String> permissions);

  /// Requests [permissions]: the state of each afterwards and whether a
  /// dialog was shown.
  Future<(Map<String, AndroidPermissionState>, PromptDialog)> request(
    List<String> permissions,
  );

  /// Opens the settings screen [action], or the app's page if it cannot
  /// open and [fallBackToApp]; false if nothing could be opened.
  bool openSettings(
    String action, {
    required bool withPackage,
    bool fallBackToApp = true,
  });

  /// Opens the settings screen [action] for this app, with the package in
  /// the app package extra; false if nothing could be opened.
  bool openSettingsForApp(String action);

  /// Whether Android suggests explaining why the app needs any of
  /// [permissions] before asking again.
  bool shouldShowRationale(List<String> permissions);

  /// An event each time the system broadcast [action] arrives, while
  /// listened to.
  Stream<void> broadcasts(String action);

  /// Starts the activity [action] for a result: true if it returned OK,
  /// false if it was canceled, and null if the activity of the app went away
  /// (or a newer call replaced this one) before an answer. Throws a
  /// [GrantException] if it could not start.
  Future<bool?> startForResult(String action);
}

/// [AndroidPlatform] through the JNIgen bindings of `GrantBridge`.
final class JniAndroidPlatform extends AndroidPlatform {
  /// Creates the platform.
  const JniAndroidPlatform();

  @override
  AndroidVersion get version =>
      (sdk: GrantBridge.sdkInt(), targetSdk: GrantBridge.targetSdk());

  @override
  Set<String> get declared => GrantBridge.declaredPermissions()
      .toDartString(releaseOriginal: true)
      .split('\n')
      .where((p) => p.isNotEmpty)
      .toSet();

  @override
  Map<String, AndroidPermissionState> states(List<String> permissions) {
    final codes = GrantBridge.states(permissions.join('\n').toJString())
        .toDartString(releaseOriginal: true);
    return decodeAndroidStates(permissions, codes);
  }

  @override
  Future<(Map<String, AndroidPermissionState>, PromptDialog)> request(
    List<String> permissions,
  ) async {
    final done = Completer<String>();
    GrantBridge.request(
      permissions.join('\n').toJString(),
      GrantBridge$ResultListener.implement(
        $GrantBridge$ResultListener(
          onResult: (r) => done.complete(r.toDartString(releaseOriginal: true)),
          onResult$async: true,
        ),
      ),
    );
    return decodeAndroidRequest(permissions, await done.future);
  }

  @override
  bool openSettings(
    String action, {
    required bool withPackage,
    bool fallBackToApp = true,
  }) =>
      GrantBridge.openSettings(action.toJString(), withPackage, fallBackToApp);

  @override
  bool openSettingsForApp(String action) =>
      GrantBridge.openSettingsForApp(action.toJString());

  @override
  bool shouldShowRationale(List<String> permissions) =>
      GrantBridge.shouldShowRationale(permissions.join('\n').toJString());

  @override
  Stream<void> broadcasts(String action) {
    late StreamController<void> controller;
    var id = 0;
    controller = StreamController<void>(
      onListen: () {
        // A hot restart leaves the receivers of the old isolate registered.
        stopStaleWatchers(GrantBridge.unwatchEngine, GrantBridge.unwatchEngine);
        id = GrantBridge.watchBroadcast(
          currentEngineId ?? -1,
          action.toJString(),
          GrantBridge$EventListener.implement(
            $GrantBridge$EventListener(
              onEvent: () {
                if (!controller.isClosed) controller.add(null);
              },
              onEvent$async: true,
            ),
          ),
        );
      },
      onCancel: () {
        if (id != 0) GrantBridge.unwatch(id);
        id = 0;
      },
    );
    return controller.stream;
  }

  @override
  Future<bool?> startForResult(String action) async {
    final done = Completer<String>();
    GrantBridge.startForResult(
      action.toJString(),
      GrantBridge$ResultListener.implement(
        $GrantBridge$ResultListener(
          onResult: (r) => done.complete(r.toDartString(releaseOriginal: true)),
          onResult$async: true,
        ),
      ),
    );
    final result = await done.future;
    if (result.startsWith('e:')) throw GrantException(result.substring(2));
    return switch (result) {
      'ok' => true,
      'gone' => null,
      _ => false,
    };
  }
}

/// Decodes the per-permission codes of `GrantBridge.states`: 'g' granted,
/// 'n' never requested, anything else denied.
Map<String, AndroidPermissionState> decodeAndroidStates(
  List<String> permissions,
  String codes,
) => {
  for (var i = 0; i < permissions.length; i++)
    permissions[i]: switch (i < codes.length ? codes[i] : '') {
      'g' => AndroidPermissionState.granted,
      'n' => AndroidPermissionState.notRequested,
      _ => AndroidPermissionState.denied,
    },
};

/// Decodes the result of `GrantBridge.request`: 'g' or 'd' per permission, a
/// colon and 's' (dialog shown), 'n' (not shown) or 'u' (not known); or 'e:'
/// and a message.
(Map<String, AndroidPermissionState>, PromptDialog) decodeAndroidRequest(
  List<String> permissions,
  String result,
) {
  if (result.startsWith('e:')) throw GrantException(result.substring(2));
  final colon = result.lastIndexOf(':');
  final codes = colon < 0 ? result : result.substring(0, colon);
  return (
    {
      for (var i = 0; i < permissions.length; i++)
        permissions[i]: i < codes.length && codes[i] == 'g'
            ? AndroidPermissionState.granted
            : AndroidPermissionState.denied,
    },
    switch (colon < 0 ? '' : result.substring(colon + 1)) {
      's' => PromptDialog.shown,
      'u' => PromptDialog.unknown,
      _ => PromptDialog.notShown,
    },
  );
}

/// Runtime permissions and settings screens, shared by the permission
/// packages.
abstract final class AndroidPermissions {
  static AndroidPlatform _platform = const JniAndroidPlatform();
  static AndroidVersion? _version;
  static Set<String>? _declared;

  /// The device calls. Tests set a fake; setting it clears the cached
  /// version and manifest.
  static AndroidPlatform get platform => _platform;
  static set platform(AndroidPlatform value) {
    _platform = value;
    _version = null;
    _declared = null;
  }

  /// The device's Android version and the app's target SDK. Not cached
  /// while the plugin has no context yet (target SDK 0).
  static AndroidVersion get version {
    if (_version case final v?) return v;
    final v = _platform.version;
    if (v.targetSdk > 0) _version = v;
    return v;
  }

  /// The permissions in the app's merged manifest. Not cached while empty,
  /// which also happens before the plugin has a context.
  static Set<String> get declared {
    if (_declared case final d?) return d;
    final d = _platform.declared;
    if (d.isNotEmpty) _declared = d;
    return d;
  }

  /// The state of each of [permissions].
  static Map<String, AndroidPermissionState> states(List<String> permissions) =>
      permissions.isEmpty ? const {} : _platform.states(permissions);

  /// Requests [permissions] with the system dialog. Returns the state of
  /// each and whether a dialog was shown.
  static Future<(Map<String, AndroidPermissionState>, PromptDialog)> request(
    List<String> permissions,
  ) => _platform.request(permissions);

  /// Opens the settings screen [action] (with the app's package as data if
  /// [withPackage]) and waits until the app is back. If the screen cannot
  /// open, opens the app's page instead when [fallBackToApp]. False if
  /// nothing could be opened.
  static Future<bool> openSettings(
    String action, {
    bool withPackage = true,
    bool fallBackToApp = true,
  }) => openAndWaitForReturn(
    () async => _platform.openSettings(
      action,
      withPackage: withPackage,
      fallBackToApp: fallBackToApp,
    ),
  );

  /// Opens the settings screen [action] for this app (the app package
  /// extra) and waits until the app is back.
  static Future<bool> openSettingsForApp(String action) =>
      openAndWaitForReturn(() async => _platform.openSettingsForApp(action));

  /// Whether Android suggests explaining why the app needs any of
  /// [permissions] before asking again.
  static bool shouldShowRationale(List<String> permissions) =>
      permissions.isNotEmpty && _platform.shouldShowRationale(permissions);

  /// An event each time the system broadcast [action] arrives.
  static Stream<void> broadcasts(String action) => _platform.broadcasts(action);

  /// Starts the activity [action] for a result; see
  /// [AndroidPlatform.startForResult].
  static Future<bool?> startForResult(String action) =>
      _platform.startForResult(action);
}

/// A backend for runtime permissions that the app declares in its manifest.
///
/// [permissions] lists the candidates for the device's Android version; the
/// backend uses those the app declares, so apps choose, for example, only
/// `READ_CONTACTS`. No candidates means this Android version does not need
/// the permission: the status is [PermissionStatus.granted].
class AndroidPermissionBackend extends PermissionBackend {
  /// Creates the backend.
  AndroidPermissionBackend(
    this.permissions, {
    this.serviceStatusOf,
    this.serviceBroadcast,
    this.serviceSettings,
  });

  /// The system broadcast sent when the service status changes, if any.
  final String? serviceBroadcast;

  /// The system settings screen of the service, if any.
  final String? serviceSettings;

  /// The candidate permissions for an Android version.
  final List<String> Function(AndroidVersion version) permissions;

  /// The service status, if the permission has one.
  final ServiceStatus Function()? serviceStatusOf;

  /// The declared candidates for this device, or null if this Android
  /// version needs none. Throws if candidates exist but none is declared.
  List<String>? declaredPermissions() {
    final candidates = permissions(AndroidPermissions.version);
    if (candidates.isEmpty) return null;
    final declared = AndroidPermissions.declared;
    final used = [
      for (final p in candidates)
        if (declared.contains(p)) p,
    ];
    if (used.isEmpty) {
      throw GrantConfigurationException(
        'Add ${candidates.length == 1 ? 'this permission' : 'one or more of '
                  'these permissions'} to android/app/src/main/'
        'AndroidManifest.xml: '
        '${candidates.map((p) => '<uses-permission android:name="$p"/>').join(' ')}',
      );
    }
    return used;
  }

  /// The status for the states of the declared permissions. All granted:
  /// granted. Otherwise not determined if any was never requested, else
  /// denied: a request that grants some of them only is denied, since the
  /// app asked for all of them.
  PermissionStatus evaluate(Map<String, AndroidPermissionState> states) {
    if (states.values.every((s) => s == AndroidPermissionState.granted)) {
      return PermissionStatus.granted;
    }
    if (states.values.any((s) => s == AndroidPermissionState.notRequested)) {
      return PermissionStatus.notDetermined;
    }
    return PermissionStatus.denied;
  }

  @override
  Future<PermissionStatus> status(Permission permission) async {
    final used = declaredPermissions();
    if (used == null) return PermissionStatus.granted;
    return evaluate(AndroidPermissions.states(used));
  }

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    final used = declaredPermissions();
    if (used == null) {
      return const RequestResult(
        PermissionStatus.granted,
        dialog: PromptDialog.notShown,
      );
    }
    final before = AndroidPermissions.states(used);
    if (before.values.every((s) => s == AndroidPermissionState.granted)) {
      return const RequestResult(
        PermissionStatus.granted,
        dialog: PromptDialog.notShown,
      );
    }
    final (after, dialog) = await AndroidPermissions.request(used);
    return RequestResult(evaluate(after), dialog: dialog);
  }

  @override
  Future<ServiceStatus> serviceStatus(Permission permission) async =>
      serviceStatusOf?.call() ?? ServiceStatus.unsupported;

  @override
  Stream<ServiceStatus> serviceStatusChanges(Permission permission) {
    final action = serviceBroadcast;
    return watchChanges(
      () => serviceStatus(permission),
      triggers: action == null
          ? null
          : () => AndroidPermissions.broadcasts(action),
      emitFirst: true,
    );
  }

  @override
  Future<bool> shouldShowRationale(Permission permission) async {
    final used = declaredPermissions();
    return used != null && AndroidPermissions.shouldShowRationale(used);
  }

  @override
  Future<bool> openServiceSettings(Permission permission) async {
    final action = serviceSettings;
    if (action == null) return false;
    return AndroidPermissions.openSettings(
      action,
      withPackage: false,
      fallBackToApp: false,
    );
  }
}

/// A backend for a permission that the user allows on a settings screen.
class AndroidSettingsBackend extends PermissionBackend {
  /// Creates the backend.
  AndroidSettingsBackend({
    required this.granted,
    required this.action,
    required this.declaration,
    this.withPackage = true,
  });

  /// The manifest permissions that enable the permission; the app must
  /// declare at least one. Empty if none is needed.
  final List<String> declaration;

  /// Throws if the app declares none of [declaration].
  void checkDeclared() {
    if (declaration.isEmpty ||
        declaration.any(AndroidPermissions.declared.contains)) {
      return;
    }
    throw GrantConfigurationException(
      'Add ${declaration.map((p) => '<uses-permission android:name="$p"/>').join(' or ')} '
      'to android/app/src/main/AndroidManifest.xml.',
    );
  }

  /// Whether the permission is granted, or null if this Android version does
  /// not need it.
  final bool? Function() granted;

  /// The settings screen.
  final String action;

  /// Whether the screen takes the app's package as data.
  final bool withPackage;

  @override
  Future<PermissionStatus> status(Permission permission) async {
    final allowed = granted();
    if (allowed == null) return PermissionStatus.granted;
    checkDeclared();
    return allowed ? PermissionStatus.granted : PermissionStatus.denied;
  }

  @override
  Future<PermissionStatus> openSettings(
    Permission permission,
    Object? options,
  ) async {
    if (await status(permission) == PermissionStatus.granted) {
      return PermissionStatus.granted;
    }
    await AndroidPermissions.openSettings(action, withPackage: withPackage);
    return status(permission);
  }
}
