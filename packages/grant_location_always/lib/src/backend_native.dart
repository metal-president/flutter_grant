import 'dart:io' show Platform;

import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant_location/grant_location.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createLocationAlwaysPermissionBackend() {
  if (Platform.isIOS) {
    return iosLocationAlwaysPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidLocationAlwaysPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosLocationAlwaysPermissionBackend() =>
    IosLocationAlwaysBackend();

/// The Android backend.
PermissionBackend androidLocationAlwaysPermissionBackend() =>
    AndroidLocationAlwaysBackend();

/// iOS asks about always once. Asking from "not determined" shows the
/// "while in use" dialog, where choosing "while in use" can grant always
/// provisionally (as on iOS 27.2) or leave "while in use"; asking from
/// "while in use" shows the "allow always" dialog. Once iOS will not ask
/// about always again, "while in use" reads as denied, and a request shows
/// nothing.
///
/// The bridge adds 100 to the result when a dialog was shown, and 200 when
/// it cannot tell: iOS 27 keeps the app active while the "allow always"
/// dialog shows, so a request from "while in use" ends after 2 seconds, and
/// `statusChanges` reports the answer.
class IosLocationAlwaysBackend extends IosPermissionBackend
    with _LocationService {
  /// Creates the backend; [request] replaces the device call in tests.
  IosLocationAlwaysBackend({
    int Function()? readStatus,
    void Function(IosCallback done)? request,
  }) : super(
         readStatus: readStatus ?? ios.GrantLocationAlwaysBridge.status,
         startRequest: request ?? ios.GrantLocationAlwaysBridge.request,
         usageDescription:
             'NSLocationAlwaysAndWhenInUseUsageDescription and '
             'NSLocationWhenInUseUsageDescription',
         readServiceStatus: _locationServiceStatus,
         changes: () => iosEvents(
           start: (engine, port, post) =>
               ios.GrantLocationAlwaysBridge.startWatching(
                 engine,
                 port: port,
                 post: post,
               ),
           stop: ios.GrantLocationAlwaysBridge.stopWatching,
           stopEngine: ios.GrantLocationAlwaysBridge.stopWatchingEngine,
         ),
       );

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    final before = await status(permission);
    if (before != PermissionStatus.notDetermined) {
      return RequestResult(before, dialog: PromptDialog.notShown);
    }
    final code = await iosCall(startRequest);
    checkIosCode(code, usageDescription);
    return RequestResult(
      iosStatus(code % 100),
      dialog: switch (code ~/ 100) {
        1 => PromptDialog.shown,
        2 => PromptDialog.unknown,
        _ => PromptDialog.notShown,
      },
    );
  }
}

Future<ServiceStatus> _locationServiceStatus() =>
    GrantRegistry.backendFor(grant.location).serviceStatus(grant.location);

/// Location at all times shares the service of location while in use.
mixin _LocationService on PermissionBackend {
  @override
  Stream<ServiceStatus> serviceStatusChanges(Permission permission) =>
      GrantRegistry.backendFor(grant.location)
          .serviceStatusChanges(grant.location);

  @override
  Future<bool> openServiceSettings(Permission permission) =>
      GrantRegistry.backendFor(grant.location)
          .openServiceSettings(grant.location);
}

/// Android 10 and later grant background location on its own, after
/// location while in use: the request asks for that first if needed, so
/// until location is allowed, the status follows it.
/// Earlier versions include background access in location.
class AndroidLocationAlwaysBackend extends AndroidPermissionBackend
    with _LocationService {
  AndroidLocationAlwaysBackend()
    : super(
        (v) => v.sdk >= 29
            ? const ['android.permission.ACCESS_BACKGROUND_LOCATION']
            : const [
                'android.permission.ACCESS_FINE_LOCATION',
                'android.permission.ACCESS_COARSE_LOCATION',
              ],
      );

  @override
  Future<ServiceStatus> serviceStatus(Permission permission) =>
      _locationServiceStatus();

  /// Background location that was never asked for reads as location does
  /// until location is allowed: `denied` once the user declined location.
  @override
  Future<PermissionStatus> status(Permission permission) async {
    final background = await super.status(permission);
    if (AndroidPermissions.version.sdk < 29 ||
        background != PermissionStatus.notDetermined) {
      return background;
    }
    final foreground = await grant.location.status();
    return foreground.isUsable ? background : foreground;
  }

  /// Until location is allowed, the request asks for location, so Android's
  /// suggestion is the one for location. While location is denied it is
  /// true even where Android suggests nothing, as after the user closed the
  /// dialog: Google Play asks apps that use background location to explain
  /// it before the location dialog.
  @override
  Future<bool> shouldShowRationale(Permission permission) async {
    final background = await super.shouldShowRationale(permission);
    if (AndroidPermissions.version.sdk < 29) return background;
    final foreground = await grant.location.status();
    if (foreground.isUsable) return background;
    return foreground == PermissionStatus.denied ||
        await grant.location.shouldShowRationale();
  }

  @override
  Future<RequestResult> request(Permission permission, Object? options) async {
    if (AndroidPermissions.version.sdk < 29) {
      return super.request(permission, options);
    }
    // Checks the manifest before the first step shows a dialog.
    declaredPermissions();
    var dialog = PromptDialog.notShown;
    if (!(await grant.location.status()).isUsable) {
      final foreground = await grant.location.request();
      if (!foreground.status.isUsable) {
        return RequestResult(
          await status(permission),
          dialog: foreground.dialog,
        );
      }
      dialog = foreground.dialog;
    }
    final background = await super.request(permission, options);
    return RequestResult(
      background.status,
      dialog: dialog == PromptDialog.shown ? dialog : background.dialog,
    );
  }
}
