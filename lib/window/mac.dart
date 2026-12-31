import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'settings.dart';

const _macOS = MethodChannel('typstwriter/mac');

/// Asks macOS for something by the name that macOS has for it, such as "hide:".
/// macos/Runner/MainFlutterWindow.swift passes it on.
void askMacOS(String command) => _macOS.invokeMethod<void>(command);

/// Makes the title bar of a Mac light or dark. Windows and Linux do not have this
/// yet.
void colourTitleBar(Appearance appearance) {
  if (defaultTargetPlatform != TargetPlatform.macOS) return;
  _macOS.invokeMethod<void>('titleBar', switch (appearance) {
    Appearance.light => 'NSAppearanceNameAqua',
    Appearance.dark => 'NSAppearanceNameDarkAqua',
    Appearance.computer => null, // As in the settings of the Mac.
  });
}
