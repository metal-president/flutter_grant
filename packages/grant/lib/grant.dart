/// Shared types of the grant permission packages, and opening the app's
/// page in the system settings.
///
/// Apps depend on the permission packages they use, such as `grant_camera`,
/// which re-export this library and add a getter to [grant]:
///
/// ```dart
/// import 'package:grant_camera/grant_camera.dart';
///
/// final result = await grant.camera.request();
/// if (result.status == PermissionStatus.denied &&
///     result.dialog == PromptDialog.notShown) {
///   await grant.openAppSettings();
/// }
/// ```
library;

export 'src/permission.dart'
    show
        Grant,
        Permission,
        RequestablePermission,
        ServiceStatusPermission,
        SettingsPermission,
        SettingsScreenPermission,
        grant;
export 'src/types.dart';
