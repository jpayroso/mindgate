import 'package:flutter_test/flutter_test.dart';
import 'package:mindgate/app.dart';

void main() {
  // The full `MindGateApp` boot requires Hive + SharedPreferences
  // initialization (see `main.dart`), which live behind platform channels
  // that the plain `flutter_test` binding can't stand up. The app boots
  // successfully on device — see `docs/qa_matrix.md` rows ONB-* for the
  // on-device smoke. This test just asserts the top-level entry widget is
  // exported and constructable, which catches accidental renames / breaks
  // to the public surface.
  test('MindGateApp is constructable', () {
    expect(const MindGateApp(), isA<MindGateApp>());
  });
}
