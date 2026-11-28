import 'package:flutter/widgets.dart';

import '../types.dart';
import 'android.dart';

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

  /// Called when a settings screen opens, before the app comes back: the
  /// place to change [state] as the user would there.
  void Function(String action)? onOpen;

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
  bool openSettings(String action, {required bool withPackage}) {
    opened.add(withPackage ? '$action+package' : action);
    if (!canOpen) return false;
    onOpen?.call(action);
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
