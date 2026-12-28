import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Trial of the test run (R-001): this test fails on purpose. Never merge it.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('fails on purpose', (tester) async {
    expect(1 + 1, 3);
  });
}
