import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:meta/meta.dart';

import 'backend.dart';

/// App tracking (App Tracking Transparency) permission. Reach it as `grant.appTracking`.
///
/// iOS only: Android and the web report [PermissionStatus.unsupported].
final class AppTrackingPermission extends RequestablePermission {
  const AppTrackingPermission._() : super('appTracking');

  /// Asks the user, if the system still can. The result tells whether a
  /// dialog was shown; see [RequestResult.dialog].
  ///
  /// The parameters choose the prompt of iOS 27.2 and later in the EU, a
  /// full-page sheet with the text of `NSUserTrackingMarkdownUsageDescription`
  /// (France, Germany, Italy, Poland and Romania show only that sheet).
  /// Before iOS 27.2 and outside the EU, iOS shows the usual prompt.
  ///
  /// - [preferExpandedInterface]: shows the sheet in the rest of the EU too.
  /// - [additionalInformation]: adds an Additional Information button to the
  ///   sheet. A tap closes it without an answer and returns
  ///   [PermissionStatus.notDetermined] with [PromptDialog.shown]: show the
  ///   app's own explanation, then call [request] again.
  ///
  /// In the EU, iOS shows the prompt again a year after the user answered.
  /// So with either parameter, iOS 27.2 and later are asked even when the
  /// status is [PermissionStatus.denied]; if it stays denied, the dialog is
  /// [PromptDialog.unknown], since iOS does not tell whether it showed the
  /// prompt. Without the parameters, a denied status returns at once.
  @override
  Future<RequestResult> request({
    bool preferExpandedInterface = false,
    bool additionalInformation = false,
  }) => backend.request(
    this,
    AppTrackingRequestOptions(
      preferExpandedInterface: preferExpandedInterface,
      additionalInformation: additionalInformation,
    ),
  );

  @override
  PermissionBackend createBackend() => createAppTrackingPermissionBackend();
}

/// Adds [appTracking] to [grant].
extension GrantAppTracking on Grant {
  /// App tracking (App Tracking Transparency) permission.
  AppTrackingPermission get appTracking => const AppTrackingPermission._();
}

/// The options of an app tracking request, as passed to the backend (and
/// seen by `FakeGrant.onRequestWith`).
@immutable
final class AppTrackingRequestOptions {
  /// Creates options.
  const AppTrackingRequestOptions({
    this.preferExpandedInterface = false,
    this.additionalInformation = false,
  });

  /// The full-page sheet in the whole EU (iOS 27.2 and later).
  final bool preferExpandedInterface;

  /// An Additional Information button on the sheet (iOS 27.2 and later).
  final bool additionalInformation;

  @override
  bool operator ==(Object other) =>
      other is AppTrackingRequestOptions &&
      other.preferExpandedInterface == preferExpandedInterface &&
      other.additionalInformation == additionalInformation;

  @override
  int get hashCode =>
      Object.hash(preferExpandedInterface, additionalInformation);

  @override
  String toString() =>
      'AppTrackingRequestOptions(preferExpandedInterface: '
      '$preferExpandedInterface, additionalInformation: $additionalInformation)';
}
