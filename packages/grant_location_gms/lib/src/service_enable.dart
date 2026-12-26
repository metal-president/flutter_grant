import 'package:grant/grant_platform.dart';
import 'package:grant_location/grant_location.dart';
import 'package:meta/meta.dart';

import 'enabler.dart';

/// The options of [GrantLocationGms.requestServiceEnable], as passed to the
/// backend (and seen in `FakeGrant.calls`).
@immutable
final class LocationServiceEnableOptions {
  /// Creates options.
  const LocationServiceEnableOptions({this.highAccuracy = false});

  /// Whether the request also asks for the "Google Location Accuracy"
  /// improvement.
  final bool highAccuracy;

  @override
  bool operator ==(Object other) =>
      other is LocationServiceEnableOptions &&
      other.highAccuracy == highAccuracy;

  @override
  int get hashCode => highAccuracy.hashCode;

  @override
  String toString() =>
      'LocationServiceEnableOptions(highAccuracy: $highAccuracy)';
}

/// The call in progress of each fake: another one waits for it, whatever its
/// options, as `GrantLocationGmsBridge` does on a device.
final _inProgress = Expando<Future<ServiceEnableResult>>();

/// Adds [requestServiceEnable] to `grant.location`.
extension GrantLocationGms on LocationPermission {
  /// Asks the user to turn on location services and completes with the
  /// outcome; [ServiceEnableResult.enabled] means location is on.
  ///
  /// On Android with Google Play services, shows the dialog that fixes the
  /// location settings (only when they do not meet the request). Without
  /// Google Play services, opens the location settings if location is off, and
  /// reports the state once the user is back
  /// ([ServiceEnableResult.settingsOpened] if location is still off then). iOS
  /// and the web return [ServiceEnableResult.unsupported].
  ///
  /// By default the check asks only for location to be on. With
  /// [highAccuracy] it also asks for the "Google Location Accuracy"
  /// improvement: the dialog can then appear while location is on, and the
  /// result is [ServiceEnableResult.enabled] even if the user declines it.
  ///
  /// Guarantees: the future always completes, also when the activity goes
  /// away or the engine is detached during the dialog
  /// ([ServiceEnableResult.notShown]). A call while another is in progress
  /// waits for it and returns the same result. Before returning anything but
  /// [ServiceEnableResult.enabled], the location state is read again, so a
  /// result other than enabled means location is off. Only an unexpected
  /// failure of Google Play services throws a [GrantException].
  ///
  /// In tests, set the result with
  /// `fake.onRequestServiceEnable(grant.location, result)`; the call records
  /// [LocationServiceEnableOptions] with [highAccuracy]. A call that waits for
  /// another records nothing.
  Future<ServiceEnableResult> requestServiceEnable({
    bool highAccuracy = false,
  }) async {
    final backend = GrantRegistry.backendFor(this);
    if (backend is GrantBackend) {
      return _inProgress[backend] ??= backend
          .requestServiceEnable(
            this,
            LocationServiceEnableOptions(highAccuracy: highAccuracy),
          )
          .whenComplete(() => _inProgress[backend] = null);
    }
    return enableLocationService(this, highAccuracy: highAccuracy);
  }
}
