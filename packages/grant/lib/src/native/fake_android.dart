import 'dart:async';

import 'package:flutter/widgets.dart';

import '../types.dart';
import 'android.dart';

const _appPage = 'android.settings.APPLICATION_DETAILS_SETTINGS';

/// An [AndroidPlatform] for the tests of grant packages: runs the Android
/// backends on the Dart VM. Install it with [AndroidPermissions.platform].
class FakeAndroidPlatform extends AndroidPlatform {
  /// Creates the fake.
  FakeAndroidPlatform({
    this.version = (sdk: 36, targetSdk: 36),
    Set<String>? declared,
  }) : declared = declared ?? {};

  @override
  AndroidVersion version;

  @override
  Set<String> declared;

  /// The state of each permission; missing ones were never requested.
  final Map<String, AndroidPermissionState> state = {};

  /// The permissions a request grants; it denies the others.
  Set<String> grantOnRequest = {};

  /// Whether a request shows a dialog.
  PromptDialog dialog = PromptDialog.shown;

  /// The permissions of each request, in order.
  final List<List<String>> requests = [];

  /// The settings screens opened, as `action` or `action+package`.
  final List<String> opened = [];

  /// Whether settings screens open. When they do, the fake also reports
  /// the app leaving and coming back, as the user would.
  bool canOpen = true;

  /// Whether the app's page opens in place of a screen that cannot open,
  /// for callers that allow it (`fallBackToApp`). Off by default, so that
  /// [canOpen] alone decides.
  bool canOpenAppPage = false;

  /// Called when a settings screen opens, before the app comes back: the
  /// place to change [state] as the user would there.
  void Function(String action)? onOpen;

  /// The permissions for which Android suggests explaining why the app
  /// needs them.
  Set<String> rationale = {};

  /// What activities started for a result return: true for OK, false for
  /// canceled, null when the app's activity went away first.
  bool? activityResult = true;

  /// Whether activities can be started for a result; when not, starting one
  /// throws a [GrantException], as without an activity to start it from.
  bool canStartForResult = true;

  /// The activities started for a result, in order.
  final List<String> startedForResult = [];

  final Map<String, StreamController<void>> _broadcasts = {};

  /// Sends the system broadcast [action] to its listeners.
  void broadcast(String action) => _broadcasts[action]?.add(null);

  @override
  Map<String, AndroidPermissionState> states(List<String> permissions) => {
    for (final p in permissions)
      p: state[p] ?? AndroidPermissionState.notRequested,
  };

  @override
  Future<(Map<String, AndroidPermissionState>, PromptDialog)> request(
    List<String> permissions,
  ) async {
    requests.add(permissions);
    for (final p in permissions) {
      state[p] = grantOnRequest.contains(p)
          ? AndroidPermissionState.granted
          : AndroidPermissionState.denied;
    }
    return (states(permissions), dialog);
  }

  @override
  bool openSettingsForApp(String action) =>
      openSettings('$action+app', withPackage: false);

  @override
  bool shouldShowRationale(List<String> permissions) =>
      permissions.any(rationale.contains);

  @override
  Stream<void> broadcasts(String action) =>
      _broadcasts.putIfAbsent(action, StreamController<void>.broadcast).stream;

  @override
  Future<bool?> startForResult(String action) async {
    startedForResult.add(action);
    if (!canStartForResult) throw const GrantException('No activity.');
    return activityResult;
  }

  @override
  bool openSettings(
    String action, {
    required bool withPackage,
    bool fallBackToApp = true,
  }) {
    opened.add(withPackage ? '$action+package' : action);
    var shown = action;
    if (!canOpen) {
      // Like GrantBridge: the app's page is the fallback, not its own.
      if (!fallBackToApp || !canOpenAppPage || action == _appPage) return false;
      opened.add('$_appPage+package');
      shown = _appPage;
    }
    onOpen?.call(shown);
    final binding = WidgetsBinding.instance;
    for (final state in const [
      AppLifecycleState.resumed,
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    return true;
  }
}
