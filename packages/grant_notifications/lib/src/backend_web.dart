import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'package:grant/grant.dart';
import 'package:grant/grant_platform.dart';
import 'package:grant/grant_web.dart';

/// The backend on the web.
PermissionBackend createNotificationsPermissionBackend() =>
    WebPermissionBackend(
      readStatus: () async => _notification == null
          ? PermissionStatus.unsupported
          : webPermissionState(web.Notification.permission),
      ask: () async => webPermissionState(
        (await web.Notification.requestPermission().toDart).toDart,
      ),
      changes: () => webPermissionChanges('notifications'),
    );

@JS('Notification')
external JSObject? get _notification;
