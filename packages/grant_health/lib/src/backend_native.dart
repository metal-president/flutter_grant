import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';
import 'package:objective_c/objective_c.dart';

import 'native/android_bindings.g.dart' as android;
import 'native/ios_bindings.g.dart' as ios;
import 'permission.dart';

/// The backend for this platform.
PermissionBackend createHealthPermissionBackend() {
  if (Platform.isIOS) {
    return iosHealthPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidHealthPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosHealthPermissionBackend() => IosHealthBackend();

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidHealthPermissionBackend({
  bool Function()? healthConnectAvailable,
}) => AndroidPermissionBackend(
  androidHealthPermissions,
  serviceStatusOf: () =>
      (healthConnectAvailable ??
          android.GrantHealthBridge.healthConnectAvailable)()
      ? ServiceStatus.enabled
      : ServiceStatus.notAvailable,
);

const _healthPrefix = 'android.permission.health.';
const _bodySensors = 'android.permission.BODY_SENSORS';

/// The Health Connect permissions the app declares; before Android 16 (or
/// for apps that target an earlier version) also BODY_SENSORS, which
/// Android 16 replaces with the health permissions.
List<String> androidHealthPermissions(AndroidVersion v) {
  final health = [
    for (final p in AndroidPermissions.declared)
      if (p.startsWith(_healthPrefix)) p,
  ]..sort();
  if (v.sdk >= 36 && v.targetSdk >= 36) {
    return health.isEmpty ? const ['${_healthPrefix}READ_HEART_RATE'] : health;
  }
  return [_bodySensors, if (v.sdk >= 34) ...health];
}

/// Calls a Swift bridge method that takes read and write types.
typedef HealthCall = void Function(String read, String write, IosCallback done);

class IosHealthBackend extends PermissionBackend {
  /// Creates the backend; the parameters replace the device calls in tests.
  IosHealthBackend({
    HealthCall? readStatus,
    HealthCall? ask,
    bool Function()? available,
  }) : _readStatus =
           readStatus ??
           ((read, write, done) => ios.GrantHealthBridge.status(
             read.toNSString(),
             write: write.toNSString(),
             done: done,
           )),
       _ask =
           ask ??
           ((read, write, done) => ios.GrantHealthBridge.request(
             read.toNSString(),
             write: write.toNSString(),
             done: done,
           )),
       _available = available ?? ios.GrantHealthBridge.isAvailable;

  final HealthCall _readStatus;
  final HealthCall _ask;
  final bool Function() _available;

  static (String, String) _types(Permission permission) {
    final p = permission as HealthPermission;
    if (p.iosRead.isEmpty && p.iosWrite.isEmpty) {
      throw ArgumentError(
        'On iOS, choose the HealthKit types: '
        'grant.health.withIosTypes(read: {...}, write: {...}).',
      );
    }
    return (p.iosRead.join(','), p.iosWrite.join(','));
  }

  static void _check(int code) {
    if (code == -3) {
      throw ArgumentError(
        'Unknown HealthKit type identifier, or a write type that cannot be '
        'written.',
      );
    }
    checkIosCode(
      code,
      'NSHealthShareUsageDescription (reading) and '
      'NSHealthUpdateUsageDescription (writing)',
      capability: 'HealthKit',
    );
  }

  @override
  Future<PermissionStatus> status(Permission permission) async {
    final (read, write) = _types(permission);
    final code = await iosCall((done) => _readStatus(read, write, done));
    _check(code);
    return iosStatus(code);
  }

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    final before = await status(permission);
    if (before != PermissionStatus.notDetermined) {
      return RequestResult(before, dialog: PromptDialog.notShown);
    }
    final (read, write) = _types(permission);
    final code = await iosCall((done) => _ask(read, write, done));
    _check(code);
    final after = iosStatus(code);
    return RequestResult(after, dialog: iosDialog(before, after));
  }

  @override
  Future<ServiceStatus> serviceStatus(Permission permission) async =>
      _available() ? ServiceStatus.enabled : ServiceStatus.notAvailable;
}
