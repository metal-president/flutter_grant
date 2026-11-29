import 'package:material_ui/material_ui.dart';
import 'package:grant_all_files/grant_all_files.dart';
import 'package:grant_app_tracking/grant_app_tracking.dart';
import 'package:grant_battery_optimization/grant_battery_optimization.dart';
import 'package:grant_bluetooth/grant_bluetooth.dart';
import 'package:grant_calendar/grant_calendar.dart';
import 'package:grant_camera/grant_camera.dart';
import 'package:grant_contacts/grant_contacts.dart';
import 'package:grant_exact_alarm/grant_exact_alarm.dart';
import 'package:grant_focus_status/grant_focus_status.dart';
import 'package:grant_full_screen_intent/grant_full_screen_intent.dart';
import 'package:grant_health/grant_health.dart';
import 'package:grant_homekit/grant_homekit.dart';
import 'package:grant_install_packages/grant_install_packages.dart';
import 'package:grant_local_network/grant_local_network.dart';
import 'package:grant_location_always/grant_location_always.dart';
import 'package:grant_media_library/grant_media_library.dart';
import 'package:grant_microphone/grant_microphone.dart';
import 'package:grant_motion/grant_motion.dart';
import 'package:grant_nearby_wifi/grant_nearby_wifi.dart';
import 'package:grant_notification_policy/grant_notification_policy.dart';
import 'package:grant_notifications/grant_notifications.dart';
import 'package:grant_overlay/grant_overlay.dart';
import 'package:grant_phone/grant_phone.dart';
import 'package:grant_photos/grant_photos.dart';
import 'package:grant_reminders/grant_reminders.dart';
import 'package:grant_siri/grant_siri.dart';
import 'package:grant_sms/grant_sms.dart';
import 'package:grant_speech/grant_speech.dart';

void main() => runApp(const ExampleApp());

/// Every permission of the grant packages.
final List<Permission> permissions = [
  grant.camera,
  grant.microphone,
  grant.photos,
  grant.photosAdd,
  grant.calendarWrite,
  grant.location,
  grant.locationAlways,
  grant.motion,
  grant.contacts,
  grant.calendar,
  grant.notifications,
  grant.bluetooth,
  grant.mediaLibrary,
  grant.health.withIosTypes(read: {'HKQuantityTypeIdentifierStepCount'}),
  grant.localNetwork,
  grant.reminders,
  grant.speech,
  grant.appTracking,
  grant.siri,
  grant.focusStatus,
  grant.homeKit,
  grant.phone,
  grant.sms,
  grant.nearbyWifi,
  grant.exactAlarm,
  grant.overlay,
  grant.installPackages,
  grant.batteryOptimization,
  grant.allFiles,
  grant.notificationPolicy,
  grant.fullScreenIntent,
];

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'grant example',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const PermissionsPage(),
    );
  }
}

class PermissionsPage extends StatelessWidget {
  const PermissionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('grant'),
        actions: [
          TextButton(
            onPressed: grant.openAppSettings,
            child: const Text('App settings'),
          ),
        ],
      ),
      body: ListView(
        children: [
          for (final permission in permissions)
            PermissionTile(permission: permission),
        ],
      ),
    );
  }
}

/// Shows the state of one permission, with a button to ask for it.
class PermissionTile extends StatefulWidget {
  const PermissionTile({super.key, required this.permission});

  final Permission permission;

  @override
  State<PermissionTile> createState() => _PermissionTileState();
}

class _PermissionTileState extends State<PermissionTile> {
  String _state = '…';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh([String? prefix]) => _run(() async {
    final permission = widget.permission;
    final status = await permission.status();
    final service = permission is ServiceStatusPermission
        ? ', service ${(await permission.serviceStatus()).name}'
        : '';
    return '${prefix ?? ''}${status.name}$service';
  });

  Future<void> _ask() => _run(() async {
    switch (widget.permission) {
      case final RequestablePermission p:
        final result = await p.request();
        await _refresh('dialog ${result.dialog.name}: ');
        return null;
      case final SettingsPermission p:
        await p.openSettings();
        await _refresh();
        return null;
    }
    return null;
  });

  Future<void> _run(Future<String?> Function() action) async {
    try {
      final state = await action();
      if (state != null && mounted) setState(() => _state = state);
    } on Exception catch (e) {
      if (mounted) setState(() => _state = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.permission is SettingsPermission
        ? 'Settings'
        : 'Request';
    return ListTile(
      title: Text(widget.permission.name),
      subtitle: Text(_state),
      trailing: FilledButton.tonal(onPressed: _ask, child: Text(label)),
    );
  }
}
