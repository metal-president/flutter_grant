import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:meta/meta.dart';

import 'backend.dart';

/// Location (while in use) permission. Reach it as `grant.location`.
///
/// Supported on iOS, Android and the web.
final class LocationPermission extends RequestablePermission
    with ServiceStatusPermission {
  const LocationPermission._() : super('location');

  /// Asks for precise location when the user allowed approximate location
  /// only ([PermissionStatus.limited]); otherwise returns the status.
  ///
  /// Android 12 and later show the dialog that upgrades to precise location,
  /// unless the app declares `ACCESS_FINE_LOCATION` only for the location
  /// button of Android 17 (`onlyForLocationButton`): then no dialog shows.
  /// iOS 14 and later grant precise location for this session only: pass
  /// [purposeKey], a key of NSLocationTemporaryUsageDescriptionDictionary in
  /// Info.plist (required on iOS). The web returns the status.
  Future<RequestResult> requestPrecise({String? purposeKey}) =>
      backend.requestMore(this, PreciseLocationOptions(purposeKey: purposeKey));

  @override
  PermissionBackend createBackend() => createLocationPermissionBackend();
}

/// Adds [location] to [grant].
extension GrantLocation on Grant {
  /// Location (while in use) permission.
  LocationPermission get location => const LocationPermission._();
}

/// The options of [LocationPermission.requestPrecise], as passed to the
/// backend (and seen in `FakeGrant.calls`).
@immutable
final class PreciseLocationOptions {
  /// Creates options.
  const PreciseLocationOptions({this.purposeKey});

  /// The iOS purpose key: a key of NSLocationTemporaryUsageDescriptionDictionary.
  final String? purposeKey;

  @override
  bool operator ==(Object other) =>
      other is PreciseLocationOptions && other.purposeKey == purposeKey;

  @override
  int get hashCode => purposeKey.hashCode;

  @override
  String toString() => 'PreciseLocationOptions(purposeKey: $purposeKey)';
}
