import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/android_bindings.g.dart' as android;
import 'native/ios_bindings.g.dart' as ios;
import 'permission.dart';

/// The backend for this platform.
PermissionBackend createNotificationsPermissionBackend() {
  if (Platform.isIOS) {
    return iosNotificationsPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidNotificationsPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosNotificationsPermissionBackend() =>
    IosNotificationsBackend();

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidNotificationsPermissionBackend({
  bool Function()? enabled,
}) => switch (AndroidPermissions.version) {
  (sdk: >= 33, targetSdk: >= 33) => AndroidPermissionBackend(
    (_) => const ['android.permission.POST_NOTIFICATIONS'],
  ),
  _ => AndroidNotificationsBackend(enabled: enabled),
};

/// iOS shows the dialog while the status is not determined, and again for a
/// normal request after provisional authorization. A provisional request
/// shows none.
class IosNotificationsBackend extends PermissionBackend {
  /// Creates the backend; the parameters replace the device calls in tests.
  IosNotificationsBackend({
    void Function(IosCallback done)? readStatus,
    void Function(int options, IosCallback done)? ask,
  }) : _readStatus = readStatus ?? ios.GrantNotificationsBridge.status,
       _ask =
           ask ??
           ((options, done) =>
               ios.GrantNotificationsBridge.request(options, done: done));

  final void Function(IosCallback done) _readStatus;
  final void Function(int options, IosCallback done) _ask;

  @override
  Future<PermissionStatus> status(Permission permission) async =>
      iosStatus(await iosCall(_readStatus));

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    final o =
        options as NotificationRequestOptions? ??
        const NotificationRequestOptions();
    final before = await status(permission);
    final prompts =
        before == PermissionStatus.notDetermined ||
        (before == PermissionStatus.provisional && !o.provisional);
    if (!prompts) return RequestResult(before, dialog: PromptDialog.notShown);
    final bits =
        (o.alert ? 1 : 0) |
        (o.badge ? 2 : 0) |
        (o.sound ? 4 : 0) |
        (o.provisional ? 8 : 0);
    final code = await iosCall((done) => _ask(bits, done));
    checkIosCode(code, '');
    final after = iosStatus(code);
    return RequestResult(
      after,
      dialog: o.provisional ? PromptDialog.notShown : iosDialog(before, after),
    );
  }
}

/// Before Android 13 (or for apps that target an earlier version) there is
/// no runtime permission: the user turns notifications on or off in the
/// settings, so a request never shows a dialog.
class AndroidNotificationsBackend extends PermissionBackend {
  /// Creates the backend; [enabled] replaces the device call in tests.
  AndroidNotificationsBackend({bool Function()? enabled})
    : _enabled = enabled ?? android.GrantNotificationsBridge.enabled;

  final bool Function() _enabled;

  @override
  Future<PermissionStatus> status(Permission permission) async =>
      _enabled() ? PermissionStatus.granted : PermissionStatus.denied;

  @override
  Future<RequestResult> request(Permission permission, Object? options) async =>
      RequestResult(await status(permission), dialog: PromptDialog.notShown);
}
