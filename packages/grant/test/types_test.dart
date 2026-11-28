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

  test('exceptions carry their message', () {
    expect(const GrantConfigurationException('x').toString(), contains('x'));
    expect(const GrantException('y').toString(), contains('y'));
  });
}
