import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_camera/grant_camera.dart';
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

  testWidgets('shows each status and requests on tap', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
    expect(find.text('camera'), findsOneWidget);
    expect(find.text('notDetermined'), findsWidgets);

    await tester.tap(find.text('Request').first);
    await tester.pumpAndSettle();
    expect(find.text('dialog shown: granted'), findsOneWidget);
    expect(fake.requestCount(grant.camera), 1);
  });
}
