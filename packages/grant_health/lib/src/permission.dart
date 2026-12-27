import 'package:flutter/foundation.dart' show setEquals;
import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';

import 'backend.dart';

/// Health data permission. Reach it as `grant.health`.
///
/// On iOS, choose the data types first, with [withIosTypes]: without them,
/// [status], [request] and [ensure] throw an [ArgumentError].
///
/// Supported on iOS and Android; the web reports [PermissionStatus.unsupported].
final class HealthPermission extends RequestablePermission
    with ServiceStatusPermission {
  const HealthPermission._()
    : iosRead = const {},
      iosWrite = const {},
      super('health');

  const HealthPermission._types({required this.iosRead, required this.iosWrite})
    : super('health');

  /// The HealthKit types to read, such as `HKQuantityTypeIdentifierStepCount`.
  final Set<String> iosRead;

  /// The HealthKit types to write.
  final Set<String> iosWrite;

  /// The same permission for these HealthKit types (iOS). iOS asks per data
  /// type, so status and request need them; Android ignores them.
  HealthPermission withIosTypes({
    Set<String> read = const {},
    Set<String> write = const {},
  }) => HealthPermission._types(
    iosRead: Set.unmodifiable(read),
    iosWrite: Set.unmodifiable(write),
  );

  @override
  bool operator ==(Object other) =>
      other is HealthPermission &&
      setEquals(other.iosRead, iosRead) &&
      setEquals(other.iosWrite, iosWrite);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(iosRead),
    Object.hashAllUnordered(iosWrite),
  );

  @override
  PermissionBackend createBackend() => createHealthPermissionBackend();
}

/// Adds [health] to [grant].
extension GrantHealth on Grant {
  /// Health data permission.
  HealthPermission get health => const HealthPermission._();
}
