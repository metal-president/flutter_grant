import 'dart:async';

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

  /// The backend method, such as `status`, `request`, `serviceStatus`,
  /// `openSettings`, `requestMore` or `openAppSettings`.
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
  final _rationale = <String, bool>{};
  final _serviceSettings = <String, bool>{};
  final _serviceEnable = <String, ServiceStatus>{};
  final _more = <String, RequestResult Function(Object? options)>{};
  final _extensions = <String, Object? Function(Object? argument)>{};
  final _statusStreams = <String, StreamController<PermissionStatus>>{};
  final _serviceStreams = <String, StreamController<ServiceStatus>>{};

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

  /// Sets what `shouldShowRationale()` returns for [permission]. False by
  /// default.
  void setShouldShowRationale(Permission permission, bool value) =>
      _rationale[permission.name] = value;

  /// Sets what `openServiceSettings()` returns for [permission]. False by
  /// default.
  void onOpenServiceSettings(Permission permission, bool opened) =>
      _serviceSettings[permission.name] = opened;

  /// Sets the service status after `requestServiceEnable()`; it also
  /// becomes the current service status.
  void onRequestServiceEnable(Permission permission, ServiceStatus status) =>
      _serviceEnable[permission.name] = status;

  /// Sets what asking for more of [permission] returns, such as
  /// `grant.location.requestPrecise()` or `grant.photos.presentLimitedPicker()`.
  /// The result's status becomes the current status.
  void onRequestMore(Permission permission, RequestResult result) =>
      _more[permission.name] = (_) => result;

  /// Sets what the add-on call [name] on [permission] returns, such as
  /// `grant.location.requestServiceEnable()` of grant_location_gms:
  /// `onExtension(grant.location, 'requestServiceEnable', ServiceEnableResult.declined)`.
  void onExtension(Permission permission, String name, Object? result) =>
      _extensions['${permission.name}.$name'] = (_) => result;

  /// Changes the status of [permission] as the user or the OS would, and
  /// emits it on `statusChanges` if it differs.
  void emitStatus(Permission permission, PermissionStatus status) {
    final changed = _status[permission.name] != status;
    _status[permission.name] = status;
    if (changed) _statusStreams[permission.name]?.add(status);
  }

  /// Changes the service status of [permission], and emits it on
  /// `serviceStatusChanges` if it differs.
  void emitServiceStatus(Permission permission, ServiceStatus status) {
    final changed = _services[permission.name] != status;
    _services[permission.name] = status;
    if (changed) _serviceStreams[permission.name]?.add(status);
  }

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
    emitStatus(permission, r.status);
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
    if (after != null) emitStatus(permission, after);
    return after ?? _statusOf(permission);
  }

  @override
  Stream<PermissionStatus> statusChanges(Permission permission) {
    _calls.add(GrantCall('statusChanges', permission));
    return _statusStreams
        .putIfAbsent(
          permission.name,
          StreamController<PermissionStatus>.broadcast,
        )
        .stream;
  }

  @override
  Stream<ServiceStatus> serviceStatusChanges(Permission permission) {
    _calls.add(GrantCall('serviceStatusChanges', permission));
    final controller = _serviceStreams.putIfAbsent(
      permission.name,
      StreamController<ServiceStatus>.broadcast,
    );
    return Stream.multi((sink) {
      final current = _services[permission.name];
      if (current == null) {
        sink.addError(
          StateError(
            'FakeGrant: no service status for $permission. Call '
            'setServiceStatus($permission, ...) in the test setup.',
          ),
        );
      } else {
        sink.add(current);
      }
      final subscription = controller.stream.listen(sink.add);
      sink.onCancel = subscription.cancel;
    });
  }

  @override
  Future<bool> shouldShowRationale(Permission permission) async {
    _calls.add(GrantCall('shouldShowRationale', permission));
    return _rationale[permission.name] ?? false;
  }

  @override
  Future<bool> openServiceSettings(Permission permission) async {
    _calls.add(GrantCall('openServiceSettings', permission));
    return _serviceSettings[permission.name] ?? false;
  }

  @override
  Future<ServiceStatus> requestServiceEnable(Permission permission) async {
    _calls.add(GrantCall('requestServiceEnable', permission));
    final after = _serviceEnable[permission.name];
    if (after == null) {
      throw StateError(
        'FakeGrant: no result for requestServiceEnable on $permission. Call '
        'onRequestServiceEnable($permission, ...) in the test setup.',
      );
    }
    emitServiceStatus(permission, after);
    return after;
  }

  @override
  Future<RequestResult> requestMore(
    Permission permission,
    Object? options,
  ) async {
    _calls.add(GrantCall('requestMore', permission, options));
    final result = _more[permission.name];
    if (result == null) {
      throw StateError(
        'FakeGrant: no result for asking more of $permission. Call '
        'onRequestMore($permission, ...) in the test setup.',
      );
    }
    final r = result(options);
    emitStatus(permission, r.status);
    return r;
  }

  @override
  Future<Object?> callExtension(
    Permission permission,
    String name,
    Object? argument,
  ) async {
    _calls.add(GrantCall(name, permission, argument));
    final result = _extensions['${permission.name}.$name'];
    if (result == null) {
      throw StateError(
        'FakeGrant: no result for $name on $permission. Call '
        "onExtension($permission, '$name', ...) in the test setup.",
      );
    }
    return result(argument);
  }

  @override
  Future<bool> openAppSettings() async {
    _calls.add(const GrantCall('openAppSettings', null));
    if (openAppSettingsResult) {
      for (final MapEntry(:key, :value) in statusAfterAppSettings.entries) {
        emitStatus(key, value);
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
