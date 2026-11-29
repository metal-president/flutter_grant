import 'package:grant/grant_platform.dart';
import 'package:grant_location/grant_location.dart';

import 'enabler.dart';

/// The result of [GrantLocationGms.requestServiceEnable].
enum ServiceEnableResult {
  /// Location services are on: they already were, or the user turned them on.
  enabled,

  /// The location settings the request needs stay off: the user declined
  /// the dialog (including only the accuracy improvement, with
  /// `highAccuracy`), or left location off in the settings.
  declined,

  /// Google Play services cannot be used (missing, disabled or updating):
  /// the location settings opened instead, and location is still off. When
  /// the device also cannot turn location on, [notAvailable] is returned.
  playServicesUnavailable,

  /// The device cannot turn location on: it has no location hardware, a
  /// device policy forbids changing the location setting, or there is no
  /// settings screen to open. Asking again will not help. Takes precedence
  /// over [playServicesUnavailable].
  notAvailable,

  /// Nothing could be shown: there was no activity, or it went away (or the
  /// engine was detached) while the dialog was open. Location is still off;
  /// asking again later can work.
  notShown,

  /// Apps cannot ask on this platform (iOS, the web).
  unsupported,
}

/// Adds [requestServiceEnable] to `grant.location`.
extension GrantLocationGms on LocationPermission {
  /// Asks the user to turn on location services and completes with the
  /// outcome; [ServiceEnableResult.enabled] means the settings the request
  /// needs are on.
  ///
  /// On Android with Google Play services, shows the dialog that fixes the
  /// location settings (only when they do not meet the request). Without
  /// Google Play services, opens the location settings and reports the state
  /// once the user is back. iOS and the web return
  /// [ServiceEnableResult.unsupported].
  ///
  /// By default the check asks only for location to be on, so
  /// [ServiceEnableResult.enabled] matches `serviceStatus()`. With
  /// [highAccuracy] it also asks for the "Google Location Accuracy"
  /// improvement: the dialog can then appear while location is on.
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
  /// `fake.onExtension(grant.location, 'requestServiceEnable', result)`; the
  /// call records [highAccuracy] as its argument.
  Future<ServiceEnableResult> requestServiceEnable({
    bool highAccuracy = false,
  }) async {
    final backend = GrantRegistry.backendFor(this);
    if (backend is GrantBackend) {
      return await backend.callExtension(
        this,
        'requestServiceEnable',
        highAccuracy,
      ) as ServiceEnableResult;
    }
    return enableLocationService(this, highAccuracy: highAccuracy);
  }
}
