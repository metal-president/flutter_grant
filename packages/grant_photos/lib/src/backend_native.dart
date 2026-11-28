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
PermissionBackend iosPhotosPermissionBackend() => IosPermissionBackend(
  readStatus: ios.GrantPhotosBridge.status,
  startRequest: ios.GrantPhotosBridge.request,
  usageDescription: 'NSPhotoLibraryUsageDescription',
);

/// The Android backend.
PermissionBackend androidPhotosPermissionBackend() => AndroidPhotosBackend();

const _selected = 'android.permission.READ_MEDIA_VISUAL_USER_SELECTED';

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
