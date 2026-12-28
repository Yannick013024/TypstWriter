import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typst_writer/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // R-002, R-011: the real app, the real bridge and the official compiler.
  testWidgets('shows the page count of one line of text', (tester) async {
    await app.main();
    await tester.pumpAndSettle();

    expect(find.text('"Hello from Typst" fills 1 page'), findsOneWidget);
  });
}
