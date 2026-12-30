import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/editor/editor_tester.dart';

/// Here and not in test/, because `flutter test` draws every text with a test
/// font of its own, in which all letters are equally wide.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testEditor('D11: all letters are equally wide', 'iiii\nWWWW', (e) async {
    final [narrow, wide] = e.lineWidths;
    expect(narrow, greaterThan(0));
    expect(narrow, closeTo(wide, 0.01));
  }, on: null);
}
