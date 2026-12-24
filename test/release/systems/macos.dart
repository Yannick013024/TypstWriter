import 'desktop_system.dart';

class MacosSystem extends DesktopSystem {
  @override
  final builtApp = 'build/macos/Build/Products/Release/typst_writer.app';

  @override
  final executable = 'Contents/MacOS/typst_writer';

  @override
  final rustLibrary = 'Contents/Frameworks/rust_lib_typst_writer.framework';
}
