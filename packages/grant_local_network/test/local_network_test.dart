import 'package:flutter_test/flutter_test.dart';
import 'package:grant/testing.dart';
import 'package:grant_local_network/grant_local_network.dart';

void main() {
  late FakeGrant fake;

  setUp(() => GrantTesting.install(fake = FakeGrant()));
  tearDown(GrantTesting.reset);

  test('is grant.localNetwork', () {
    expect(grant.localNetwork.name, 'localNetwork');
    expect(grant.localNetwork, same(grant.localNetwork));
  });

  test('calls go through the installed backend', () async {
    fake.setStatus(grant.localNetwork, PermissionStatus.denied);
    expect(await grant.localNetwork.status(), PermissionStatus.denied);
    fake.onRequest(
      grant.localNetwork,
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(
      await grant.localNetwork.request(),
      const RequestResult(PermissionStatus.granted, dialog: PromptDialog.shown),
    );
    expect(await grant.localNetwork.status(), PermissionStatus.granted);
  });

  test('is unsupported off iOS, Android and the web', () async {
    GrantTesting.reset();
    expect(await grant.localNetwork.status(), PermissionStatus.unsupported);
  });
}
