import 'dart:io' show Platform;

import 'package:grant/grant.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/grant_platform.dart';

import 'native/ios_bindings.g.dart' as ios;

/// The backend for this platform.
PermissionBackend createPhotosPermissionBackend() {
  if (Platform.isIOS) {
    return iosPhotosPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidPhotosPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosPhotosPermissionBackend() => IosPhotosBackend();

/// The Android backend.
PermissionBackend androidPhotosPermissionBackend() => AndroidPhotosBackend();

/// The backend for this platform.
PermissionBackend createPhotosAddPermissionBackend() {
  if (Platform.isIOS) {
    return iosPhotosAddPermissionBackend();
  }
  if (Platform.isAndroid) {
    return androidPhotosAddPermissionBackend();
  }
  return const UnsupportedBackend();
}

/// The iOS backend.
PermissionBackend iosPhotosAddPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantPhotosBridge.statusAdd,
  startRequest: ios.GrantPhotosBridge.requestAdd,
  usageDescription: 'NSPhotoLibraryAddUsageDescription',
);

/// The Android backend.
PermissionBackend androidPhotosAddPermissionBackend() =>
    AndroidPermissionBackend(
      (v) => v.sdk >= 29
          ? const []
          : const ['android.permission.WRITE_EXTERNAL_STORAGE'],
    );

const _selected = 'android.permission.READ_MEDIA_VISUAL_USER_SELECTED';

/// iOS: shows the limited library picker while access is limited.
class IosPhotosBackend extends IosPermissionBackend {
  /// Creates the backend.
  IosPhotosBackend()
    : super(
        readStatus: ios.GrantPhotosBridge.status,
        startRequest: ios.GrantPhotosBridge.request,
        usageDescription: 'NSPhotoLibraryUsageDescription',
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
    final code = await iosCall(ios.GrantPhotosBridge.presentLimitedPicker);
    if (code == IosCode.failed) {
      throw const GrantException(
        'There is no window to show the photo picker from.',
      );
    }
    return RequestResult(iosStatus(code), dialog: PromptDialog.shown);
  }
}

/// Android 13 reads images and videos with separate permissions; Android 14
/// adds access to selected photos only, reported as limited.
class AndroidPhotosBackend extends AndroidPermissionBackend {
  AndroidPhotosBackend()
    : super(
        (v) => v.sdk >= 33
            ? [
                'android.permission.READ_MEDIA_IMAGES',
                'android.permission.READ_MEDIA_VIDEO',
                if (v.sdk >= 34) _selected,
              ]
            : const ['android.permission.READ_EXTERNAL_STORAGE'],
      );

  /// Selected photos stay as they are, as on iOS: changing the selection is
  /// [requestMore].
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

  /// Android 14 and later show the photo picker again when the app asks for
  /// the photo permissions while access is limited.
  @override
  Future<RequestResult> requestMore(
    Permission permission,
    Object? options,
  ) async {
    final before = await status(permission);
    final used = declaredPermissions();
    if (before != PermissionStatus.limited || used == null) {
      return RequestResult(before, dialog: PromptDialog.notShown);
    }
    final (after, dialog) = await AndroidPermissions.request(used);
    return RequestResult(evaluate(after), dialog: dialog);
  }

  @override
  PermissionStatus evaluate(Map<String, AndroidPermissionState> states) {
    final full = [
      for (final MapEntry(:key, :value) in states.entries)
        if (key != _selected) value,
    ];
    if (full.isNotEmpty &&
        full.every((s) => s == AndroidPermissionState.granted)) {
      return PermissionStatus.granted;
    }
    if (states[_selected] == AndroidPermissionState.granted) {
      return PermissionStatus.limited;
    }
    return super.evaluate(states);
  }
}
