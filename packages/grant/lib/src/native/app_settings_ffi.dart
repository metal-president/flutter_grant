import 'dart:io' show Platform;

import '../lifecycle.dart';
import 'android_bindings.g.dart' as android;
import 'ios.dart';
import 'ios_bindings.g.dart' as ios;

/// Opens the app's page in the system settings and waits for the return.
Future<bool> openAppSettings() {
  if (Platform.isIOS) {
    return openAndWaitForReturn(
      () async => await iosCall(ios.GrantBridge.openAppSettings) == 1,
    );
  }
  if (Platform.isAndroid) {
    return openAndWaitForReturn(
      () async => android.GrantBridge.openAppSettings(),
    );
  }
  return Future.value(false);
}
