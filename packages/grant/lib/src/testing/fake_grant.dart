import 'package:meta/meta.dart';

import '../backend.dart';
import '../permission.dart';
import '../registry.dart';
import '../types.dart';

/// Installs a [FakeGrant] for every permission.
abstract final class GrantTesting {
  /// Sends every permission call to [fake] until [reset]. Call it in
  /// `setUp`.
  static void install(FakeGrant fake) => GrantRegistry.install(fake);

  /// Goes back to the native implementations. Call it in `tearDown`.
  static void reset() => GrantRegistry.reset();
}

/// A call recorded by [FakeGrant].
@immutable
final class GrantCall {
  /// Creates a record.
  const GrantCall(this.method, this.permission, [this.options]);

  /// `status`, `request`, `serviceStatus`, `openSettings` or
  /// `openAppSettings`.
  final String method;

  /// The permission, or null for `openAppSettings`.
  final Permission? permission;

  /// The request options, such as `NotificationRequestOptions`, or null.
  final Object? options;

  @override
  String toString() =>
      'GrantCall($method${permission == null ? '' : ', $permission'}'
      '${options == null ? '' : ', $options'})';
}

/// A fake backend for app tests. Set the state of each permission the code
/// under test uses; calling a permission that was not set up throws a
/// [StateError], so tests never reach the OS.
///
/// A request returns the result set with [onRequest] and makes it the
/// current status; [openSettings] likewise. Every call is recorded in
/// [calls].
class FakeGrant extends GrantBackend {
  final _status = <String, PermissionStatus>{};
  final _requests = <String, RequestResult Function(Object? options)>{};
  final _services = <String, ServiceStatus>{};
  final _settings = <String, PermissionStatus>{};
  final _calls = <GrantCall>[];

  /// What `grant.openAppSettings()` returns. True by default.
  bool openAppSettingsResult = true;

  /// The status after `grant.openAppSettings()`, per permission, as if the
  /// user changed it there.
  final Map<Permission, PermissionStatus> statusAfterAppSettings = {};

  /// Every call, in order.
  List<GrantCall> get calls => List.unmodifiable(_calls);

  /// Sets the current status of [permission].
  void setStatus(Permission permission, PermissionStatus status) =>
      _status[permission.name] = status;

  /// Sets what requesting [permission] returns.
  void onRequest(Permission permission, RequestResult result) =>
      _requests[permission.name] = (_) => result;

  /// Sets a function that computes the request result from the request
  /// options, such as `NotificationRequestOptions`.
  void onRequestWith(
    Permission permission,
    RequestResult Function(Object? options) result,
  ) => _requests[permission.name] = result;

  /// Sets the service status of [permission].
  void setServiceStatus(Permission permission, ServiceStatus status) =>
      _services[permission.name] = status;

  /// Sets the status after the user comes back from the settings screen of
  /// [permission] (see [SettingsPermission.openSettings]).
  void onOpenSettings(Permission permission, PermissionStatus status) =>
      _settings[permission.name] = status;

  /// How many times [method] was called, for [permission] if given.
  int callCount(String method, [Permission? permission]) => _calls
      .where(
        (c) =>
            c.method == method &&
            (permission == null || c.permission?.name == permission.name),
      )
      .length;

  /// How many times [permission] was requested.
  int requestCount(Permission permission) => callCount('request', permission);

  /// Forgets the recorded calls.
  void clearCalls() => _calls.clear();

  @override
  Future<PermissionStatus> status(Permission permission) async {
    _calls.add(GrantCall('status', permission));
    return _statusOf(permission);
  }

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    _calls.add(GrantCall('request', permission, options));
    final result = _requests[permission.name];
    if (result == null) {
      throw StateError(
        'FakeGrant: no request result for $permission. Call '
        'onRequest($permission, ...) in the test setup.',
      );
    }
    final r = result(options);
    _status[permission.name] = r.status;
    return r;
  }

  @override
  Future<ServiceStatus> serviceStatus(Permission permission) async {
    _calls.add(GrantCall('serviceStatus', permission));
    return _services[permission.name] ??
        (throw StateError(
          'FakeGrant: no service status for $permission. Call '
          'setServiceStatus($permission, ...) in the test setup.',
        ));
  }

  @override
  Future<PermissionStatus> openSettings(
    Permission permission,
    Object? options,
  ) async {
    _calls.add(GrantCall('openSettings', permission, options));
    final after = _settings[permission.name];
    if (after != null) _status[permission.name] = after;
    return after ?? _statusOf(permission);
  }

  @override
  Future<bool> openAppSettings() async {
    _calls.add(const GrantCall('openAppSettings', null));
    if (openAppSettingsResult) {
      for (final MapEntry(:key, :value) in statusAfterAppSettings.entries) {
        _status[key.name] = value;
      }
    }
    return openAppSettingsResult;
  }

  PermissionStatus _statusOf(Permission permission) =>
      _status[permission.name] ??
      (throw StateError(
        'FakeGrant: no status for $permission. Call '
        'setStatus($permission, ...) in the test setup.',
      ));
}
