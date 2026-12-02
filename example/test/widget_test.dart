import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_camera/grant_camera.dart';
import 'package:grant_location_gms/grant_location_gms.dart';
import 'package:grant_example/main.dart';

void main() {
  late FakeGrant fake;

  setUp(() {
    fake = FakeGrant();
    for (final p in permissions) {
      fake.setStatus(p, PermissionStatus.notDetermined);
      if (p is ServiceStatusPermission) {
        fake.setServiceStatus(p, ServiceStatus.enabled);
      }
    }
    fake.onRequest(
      grant.camera,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    GrantTesting.install(fake);
  });
  tearDown(GrantTesting.reset);

  Finder tileOf(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(ListTile));

  testWidgets('shows each status and requests on tap', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
    expect(find.text('camera'), findsOneWidget);
    expect(find.text('notDetermined'), findsWidgets);

    await tester.tap(find.text('Request').first);
    await tester.pumpAndSettle();
    expect(find.text('granted · last: dialog shown: granted'), findsOneWidget);
    expect(fake.requestCount(grant.camera), 1);
  });

  testWidgets('follows status and service changes', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
    expect(find.text('notDetermined · service enabled'), findsWidgets);

    fake.emitStatus(grant.camera, PermissionStatus.denied);
    fake.emitServiceStatus(grant.location, ServiceStatus.disabled);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: tileOf('camera'), matching: find.text('denied')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: tileOf('location'),
        matching: find.text('notDetermined · service disabled'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('asks for precise location from the menu', (tester) async {
    fake.onRequestMore(
      grant.location,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: tileOf('location'),
        matching: find.byType(PopupMenuButton<PermissionAction>),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Request precise'));
    await tester.pumpAndSettle();

    final call = fake.calls.singleWhere((c) => c.method == 'requestMore');
    expect(call.permission, grant.location);
    expect(
      call.options,
      const PreciseLocationOptions(purposeKey: preciseLocationPurposeKey),
    );
    expect(
      find.text(
        'granted · service enabled · last: precise, dialog shown: granted',
      ),
      findsOneWidget,
    );
  });

  testWidgets('runs ensure() with the app dialogs from the menu', (
    tester,
  ) async {
    fake.onRequest(
      grant.camera,
      const RequestResult(
        PermissionStatus.denied,
        dialog: PromptDialog.notShown,
      ),
    );
    fake.statusAfterAppSettings[grant.camera] = PermissionStatus.granted;
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: tileOf('camera'),
        matching: find.byType(PopupMenuButton<PermissionAction>),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ensure'));
    await tester.pumpAndSettle();
    expect(find.text('Allow camera?'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Turn on camera in the settings'), findsOneWidget);

    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(fake.requestCount(grant.camera), 1);
    expect(fake.callCount('openAppSettings'), 1);
    expect(
      find.descendant(
        of: tileOf('camera'),
        matching: find.text('granted · last: ensure: granted'),
      ),
      findsOneWidget,
    );
  });
}
