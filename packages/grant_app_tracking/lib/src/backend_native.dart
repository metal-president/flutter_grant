import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;
import 'permission.dart';

/// The backend for this platform.
PermissionBackend createAppTrackingPermissionBackend() {
  if (Platform.isIOS) {
    return iosAppTrackingPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend; the parameters replace device calls in tests.
PermissionBackend iosAppTrackingPermissionBackend({
  int Function()? readStatus,
  void Function(IosCallback done)? request,
  void Function(int options, IosCallback done)? requestExpanded,
}) => IosAppTrackingBackend(
  readStatus: readStatus ?? ios.GrantAppTrackingBridge.status,
  startRequest: request ?? ios.GrantAppTrackingBridge.request,
  startExpandedRequest:
      requestExpanded ??
      (options, done) =>
          ios.GrantAppTrackingBridge.requestExpanded(options, done: done),
);

/// iOS: asks with the prompt of iOS 27.2 and later when the request has
/// an option set (see [AppTrackingRequestOptions]).
class IosAppTrackingBackend extends IosPermissionBackend {
  /// Creates the backend; the functions are the bridge's, or replace it in
  /// tests.
  IosAppTrackingBackend({
    required super.readStatus,
    required super.startRequest,
    required this.startExpandedRequest,
  }) : super(usageDescription: 'NSUserTrackingUsageDescription');

  /// Starts the request with the prompt of iOS 27.2 and later, with the
  /// options as bits; the bridge calls `done` with a code of
  /// `GrantAppTrackingBridge.requestExpanded`.
  final void Function(int options, IosCallback done) startExpandedRequest;

  /// 100 plus the status code: iOS has the prompt of iOS 27.2 and later.
  static const _expanded = 100;

  /// The user tapped Additional Information.
  static const _additionalInformation = 200;

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    final o =
        options as AppTrackingRequestOptions? ??
        const AppTrackingRequestOptions();
    if (!o.preferExpandedInterface && !o.additionalInformation) {
      return super.request(permission, options);
    }
    final before = await status(permission);
    if (before != PermissionStatus.notDetermined &&
        before != PermissionStatus.denied) {
      return RequestResult(before, dialog: PromptDialog.notShown);
    }
    final bits =
        (o.preferExpandedInterface ? 1 : 0) | (o.additionalInformation ? 2 : 0);
    final code = await iosCall((done) => startExpandedRequest(bits, done));
    if (code == _additionalInformation) {
      return const RequestResult(
        PermissionStatus.notDetermined,
        dialog: PromptDialog.shown,
      );
    }
    final expanded = code >= _expanded;
    final statusCode = expanded ? code - _expanded : code;
    checkIosCode(statusCode, usageDescription);
    final after = iosStatus(statusCode);
    // iOS may show the prompt again a year after the answer (EU), or not at
    // all: a denial that stays does not tell which.
    final dialog =
        expanded &&
            before == PermissionStatus.denied &&
            after == PermissionStatus.denied
        ? PromptDialog.unknown
        : iosDialog(before, after);
    return RequestResult(after, dialog: dialog);
  }
}
