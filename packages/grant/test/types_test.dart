import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant.dart';

void main() {
  test('isUsable is true for granted, limited and provisional', () {
    expect(PermissionStatus.values.where((s) => s.isUsable), [
      PermissionStatus.granted,
      PermissionStatus.limited,
      PermissionStatus.provisional,
    ]);
  });

  test('RequestResult compares by value', () {
    const a = RequestResult(
      PermissionStatus.denied,
      dialog: PromptDialog.notShown,
    );
    expect(
      a,
      const RequestResult(
        PermissionStatus.denied,
        dialog: PromptDialog.notShown,
      ),
    );
    expect(a, isNot(const RequestResult(PermissionStatus.denied)));
    expect(
      const RequestResult(PermissionStatus.granted).dialog,
      PromptDialog.unknown,
    );
    expect(a.toString(), contains('notShown'));
  });

  test('RequestResult.isUsable follows the status', () {
    for (final status in PermissionStatus.values) {
      for (final dialog in PromptDialog.values) {
        expect(RequestResult(status, dialog: dialog).isUsable, status.isUsable);
      }
    }
  });

  test('RequestResult.needsSettings is denied without a dialog only', () {
    final needs = [
      for (final status in PermissionStatus.values)
        for (final dialog in PromptDialog.values)
          if (RequestResult(status, dialog: dialog).needsSettings)
            (status, dialog),
    ];
    expect(needs, [(PermissionStatus.denied, PromptDialog.notShown)]);
  });

  test('exceptions carry their message', () {
    expect(const GrantConfigurationException('x').toString(), contains('x'));
    expect(const GrantException('y').toString(), contains('y'));
  });
}
