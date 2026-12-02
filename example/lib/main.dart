import 'dart:async';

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
import 'package:grant_location_gms/grant_location_gms.dart';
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

/// The key of NSLocationTemporaryUsageDescriptionDictionary in the iOS
/// Info.plist that says why the app asks for precise location.
const preciseLocationPurposeKey = 'ExamplePreciseLocation';

/// A call that some permissions have beyond asking, shown in a tile's menu.
typedef PermissionAction = ({String label, Future<String> Function() run});

/// The calls of [permission] beyond `request` and `openSettings`.
List<PermissionAction> actionsOf(Permission permission) => [
  if (permission case final LocationPermission p) ...[
    (
      label: 'Request precise',
      run: () async {
        final result = await p.requestPrecise(
          purposeKey: preciseLocationPurposeKey,
        );
        return 'precise, dialog ${result.dialog.name}: ${result.status.name}';
      },
    ),
    (
      label: 'Turn on location',
      run: () async => 'turn on: ${(await p.requestServiceEnable()).name}',
    ),
  ],
  if (permission case final AppTrackingPermission p)
    (
      label: 'Request with the EU sheet',
      run: () async {
        final result = await p.request(
          preferExpandedInterface: true,
          additionalInformation: true,
        );
        return 'EU sheet, dialog ${result.dialog.name}: ${result.status.name}';
      },
    ),
  if (permission case final BluetoothPermission p)
    (
      label: 'Turn on Bluetooth',
      run: () async => 'turn on: ${(await p.requestServiceEnable()).name}',
    ),
  if (permission case final PhotosPermission p)
    (
      label: 'Change selected photos',
      run: () async {
        final result = await p.presentLimitedPicker();
        return 'picker, dialog ${result.dialog.name}: ${result.status.name}';
      },
    ),
  // Settings-only permissions open their screen from the tile's button.
  if (permission case final SettingsScreenPermission p
      when p is! SettingsPermission)
    (
      label: 'Settings screen',
      run: () async => 'settings: ${(await p.openSettings()).name}',
    ),
  if (permission case final ServiceStatusPermission p)
    (
      label: 'Service settings',
      run: () async => await p.openServiceSettings()
          ? 'back from service settings'
          : 'no service settings',
    ),
  (
    label: 'Should show rationale',
    run: () async => 'rationale: ${await permission.shouldShowRationale()}',
  ),
];

/// Shows the state of one permission, kept current by `statusChanges` and
/// `serviceStatusChanges`, with a button to ask for it and a menu with
/// `ensure()` and its other calls.
class PermissionTile extends StatefulWidget {
  const PermissionTile({super.key, required this.permission});

  final Permission permission;

  @override
  State<PermissionTile> createState() => _PermissionTileState();
}

class _PermissionTileState extends State<PermissionTile> {
  final List<StreamSubscription<Object>> _subscriptions = [];
  String _status = '…';
  bool _statusChanged = false;
  String? _service;
  String? _outcome;

  @override
  void initState() {
    super.initState();
    final permission = widget.permission;
    _subscriptions.add(
      permission.statusChanges.listen(
        (status) => _show(() {
          _status = status.name;
          _statusChanged = true;
        }),
        onError: _showError,
      ),
    );
    if (permission is ServiceStatusPermission) {
      _subscriptions.add(
        permission.serviceStatusChanges.listen(
          (service) => _show(() => _service = service.name),
          onError: _showError,
        ),
      );
    }
    // statusChanges emits on changes only, so read the current state once,
    // unless a change arrived first.
    _run(() async {
      final status = await permission.status();
      if (!_statusChanged) _show(() => _status = status.name);
      return null;
    });
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  void _show(VoidCallback change) {
    if (mounted) setState(change);
  }

  void _showError(Object error) => _show(() => _outcome = '$error');

  Future<void> _ask() => _run(() async {
    switch (widget.permission) {
      case final RequestablePermission p:
        final result = await p.request();
        return 'dialog ${result.dialog.name}: ${result.status.name}';
      case final SettingsPermission p:
        return 'settings: ${(await p.openSettings()).name}';
    }
    return null;
  });

  /// Runs `ensure()` with the app's own dialogs: an explanation before
  /// asking, and an offer to open the settings when only they can change it.
  Future<String> _ensure() async {
    final name = widget.permission.name;
    final status = switch (widget.permission) {
      final RequestablePermission p => await p.ensure(
        explain: (reason) => _confirm(
          title: 'Allow $name?',
          message: reason == ExplainReason.firstTime
              ? 'The example asks for $name to show how grant works.'
              : 'The example needs $name to show how grant works. '
                    'It asks once more.',
          action: 'Continue',
        ),
        openSettings: (canOpen) => _confirm(
          title: 'Turn on $name in the settings',
          message: canOpen
              ? 'Only the settings can allow $name now.'
              : 'Allow $name in the site settings of the browser.',
          action: canOpen ? 'Open settings' : null,
        ),
      ),
      final SettingsPermission p => await p.ensure(
        explain: () => _confirm(
          title: 'Allow $name?',
          message: 'The next screen allows $name for the example.',
          action: 'Continue',
        ),
      ),
      _ => await widget.permission.status(),
    };
    return 'ensure: ${status.name}';
  }

  /// Shows a dialog and returns whether the user chose [action]. Without
  /// [action], the dialog only has a button to close it.
  Future<bool> _confirm({
    required String title,
    required String message,
    String? action,
  }) async {
    if (!mounted) return false;
    final chosen = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(action == null ? 'OK' : 'Not now'),
          ),
          if (action != null)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
        ],
      ),
    );
    return chosen ?? false;
  }

  /// Runs [action] and shows the outcome it returns, or what it threw.
  Future<void> _run(Future<String?> Function() action) async {
    try {
      final outcome = await action();
      if (outcome != null) _show(() => _outcome = outcome);
    } catch (e) {
      _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permission = widget.permission;
    final label = permission is SettingsPermission ? 'Settings' : 'Request';
    return ListTile(
      title: Text(permission.name),
      subtitle: Text(
        [
          _status,
          if (_service != null) 'service $_service',
          if (_outcome != null) 'last: $_outcome',
        ].join(' · '),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton.tonal(onPressed: _ask, child: Text(label)),
          PopupMenuButton<PermissionAction>(
            tooltip: 'More',
            onSelected: (action) => _run(action.run),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: (label: 'Ensure', run: _ensure),
                child: const Text('Ensure'),
              ),
              for (final action in actionsOf(permission))
                PopupMenuItem(value: action, child: Text(action.label)),
            ],
          ),
        ],
      ),
    );
  }
}
