import 'package:grant/grant_platform.dart';

/// No backend on this platform.
PermissionBackend createCalendarPermissionBackend() =>
    const UnsupportedBackend();
