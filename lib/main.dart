import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const TypstWriterApp());
}

class TypstWriterApp extends StatelessWidget {
  const TypstWriterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'TypstWriter', home: Scaffold());
  }
}
