import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant_local_network/grant_local_network.dart';
import 'package:grant_local_network/src/backend_native.dart';

void Function(IosCallback) _answer(int code) =>
    (done) => done.asFunction<void Function(int)>()(code);

void main() {
  test(
    'every request checks again, since the status is only a memory',
    () async {
      var asked = 0;
      final backend = iosLocalNetworkPermissionBackend(
        readStatus: () => IosCode.granted,
        request: (done) {
          asked++;
          _answer(IosCode.granted)(done);
        },
      );
      expect(
        await backend.request(grant.localNetwork, null),
        const RequestResult(
          PermissionStatus.granted,
          dialog: PromptDialog.notShown,
        ),
      );
      expect(asked, 1);
    },
  );

  test('a missing Info.plist entry fails clearly', () {
    final backend = iosLocalNetworkPermissionBackend(
      readStatus: () => IosCode.notDetermined,
      request: _answer(IosCode.missingUsageDescription),
    );
    expect(
      () => backend.request(grant.localNetwork, null),
      throwsA(isA<GrantConfigurationException>()),
    );
  });
}
