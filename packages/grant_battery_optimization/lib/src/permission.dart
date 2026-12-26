import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:meta/meta.dart';

import 'backend.dart';

/// Battery optimization exemption. Reach it as `grant.batteryOptimization`.
///
/// Android only: iOS and the web report [PermissionStatus.unsupported].
final class BatteryOptimizationPermission extends SettingsPermission {
  const BatteryOptimizationPermission._() : super('batteryOptimization');

  /// Shows the system dialog that asks to exempt the app from battery
  /// optimization directly, then returns the state.
  ///
  /// Needs `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` in the app's manifest
  /// (this package does not add it). Google Play allows that permission only
  /// for apps whose core function needs it; other apps should use
  /// [openSettings].
  ///
  /// A call made while the dialog is open, such as after a double tap, does
  /// not ask again: it returns the same result.
  Future<PermissionStatus> requestDirect() =>
      backend.openSettings(this, const BatteryOptimizationDirect());

  @override
  PermissionBackend createBackend() =>
      createBatteryOptimizationPermissionBackend();
}

/// Adds [batteryOptimization] to [grant].
extension GrantBatteryOptimization on Grant {
  /// Battery optimization exemption.
  BatteryOptimizationPermission get batteryOptimization =>
      const BatteryOptimizationPermission._();
}

/// The option that [BatteryOptimizationPermission.requestDirect] passes to
/// the backend's openSettings (and that `FakeGrant.calls` records).
@immutable
final class BatteryOptimizationDirect {
  /// Creates the option.
  const BatteryOptimizationDirect();

  @override
  bool operator ==(Object other) => other is BatteryOptimizationDirect;

  @override
  int get hashCode => (BatteryOptimizationDirect).hashCode;
}
