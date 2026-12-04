import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';
import 'package:objective_c/objective_c.dart';

import 'native/android_bindings.g.dart' as android;
import 'native/ios_bindings.g.dart' as ios;
import 'permission.dart';

/// The backend for this platform.
PermissionBackend createLocationPermissionBackend() {
  if (Platform.isIOS) {
    return iosLocationPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidLocationPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosLocationPermissionBackend() => IosLocationBackend();

/// The Android backend; the parameters replace device calls in tests.
PermissionBackend androidLocationPermissionBackend({
  ServiceStatus Function()? serviceStatusOf,
}) => AndroidLocationBackend(serviceStatusOf: serviceStatusOf);

const _fine = 'android.permission.ACCESS_FINE_LOCATION';
const _coarse = 'android.permission.ACCESS_COARSE_LOCATION';

/// iOS: reports changes through a location manager delegate, and asks for
/// precise location for the session with a purpose key.
class IosLocationBackend extends IosPermissionBackend {
  /// Creates the backend.
  IosLocationBackend()
    : super(
        readStatus: ios.GrantLocationBridge.status,
        startRequest: ios.GrantLocationBridge.request,
        usageDescription: 'NSLocationWhenInUseUsageDescription',
        readServiceStatus: () async => iosServiceStatus(
          await iosCall(ios.GrantLocationBridge.serviceStatus),
        ),
        changes: () => iosEvents(
          start: (engine, port, post) => ios.GrantLocationBridge.startWatching(
            engine,
            port: port,
            post: post,
          ),
          stop: ios.GrantLocationBridge.stopWatching,
          stopEngine: ios.GrantLocationBridge.stopWatchingEngine,
        ),
      );

  @override
  Future<RequestResult> requestMore(
    Permission permission,
    Object? options,
  ) async {
    final before = await status(permission);
    if (before != PermissionStatus.limited) {
      return RequestResult(before, dialog: PromptDialog.notShown);
    }
    final key = (options as PreciseLocationOptions?)?.purposeKey;
    if (key == null) {
      throw ArgumentError(
        'On iOS, requestPrecise needs purposeKey: a key of '
        'NSLocationTemporaryUsageDescriptionDictionary in Info.plist.',
      );
    }
    final code = await iosCall(
      (done) => ios.GrantLocationBridge.requestTemporaryPrecise(
        key.toNSString(),
        done: done,
      ),
    );
    checkIosCode(
      code,
      'NSLocationTemporaryUsageDescriptionDictionary with the key "$key"',
    );
    return RequestResult(iosStatus(code), dialog: PromptDialog.shown);
  }
}

/// Approximate location only (when the app also asks for precise location)
/// is reported as limited.
class AndroidLocationBackend extends AndroidPermissionBackend {
  /// Creates the backend; [serviceStatusOf] replaces the device call in tests.
  AndroidLocationBackend({ServiceStatus Function()? serviceStatusOf})
    : super(
        (_) => const [_fine, _coarse],
        serviceStatusOf:
            serviceStatusOf ??
            () => switch (android.GrantLocationBridge.serviceStatus()) {
              0 => ServiceStatus.enabled,
              1 => ServiceStatus.disabled,
              2 => ServiceStatus.notAvailable,
              _ => ServiceStatus.unknown,
            },
        serviceBroadcast: 'android.location.PROVIDERS_CHANGED',
        serviceSettings: 'android.settings.LOCATION_SOURCE_SETTINGS',
      );

  /// Approximate location stays as it is, as on iOS: asking for precise
  /// location is [requestMore].
  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    final before = await status(permission);
    if (before == PermissionStatus.limited) {
      return const RequestResult(
        PermissionStatus.limited,
        dialog: PromptDialog.notShown,
      );
    }
    return super.request(permission, options);
  }

  /// From approximate location, asks again for precise location: Android 12
  /// and later show the upgrade dialog.
  ///
  /// When the result is still approximate location and grant infers that no
  /// dialog showed, the dialog is [PromptDialog.unknown]: Android may show
  /// the upgrade dialog without leaving a sign that grant can read, and some
  /// devices stop asking after the first decline.
  @override
  Future<RequestResult> requestMore(
    Permission permission,
    Object? options,
  ) async {
    final before = await status(permission);
    if (before != PermissionStatus.limited) {
      return RequestResult(before, dialog: PromptDialog.notShown);
    }
    final (after, dialog) = await AndroidPermissions.request(const [
      _fine,
      _coarse,
    ]);
    final result = evaluate(after);
    return RequestResult(
      result,
      dialog:
          result == PermissionStatus.limited && dialog == PromptDialog.notShown
          ? PromptDialog.unknown
          : dialog,
    );
  }

  @override
  PermissionStatus evaluate(Map<String, AndroidPermissionState> states) {
    if (states[_fine] == AndroidPermissionState.granted) {
      return PermissionStatus.granted;
    }
    if (states.containsKey(_fine) &&
        states[_coarse] == AndroidPermissionState.granted) {
      return PermissionStatus.limited;
    }
    return super.evaluate(states);
  }
}
