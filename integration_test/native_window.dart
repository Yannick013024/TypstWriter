import 'dart:convert';
import 'dart:ffi' hide Size;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

// What macOS, Windows and Linux know about the window of the app. Flutter does
// not tell this, so these functions ask the libraries of the system that are in
// the app. That is like ctypes in Python.

/// The smallest size of the part of the window that Flutter draws, so without
/// the title bar and the border. As in Flutter, on a screen with this
/// [pixelRatio].
Size smallestContent(double pixelRatio) {
  if (Platform.isMacOS) {
    final size = _askSize(_macWindow, _selector('contentMinSize'));
    return Size(size.width, size.height);
  }
  if (Platform.isWindows) {
    final name = Uint16List.fromList(
      'FLUTTER_RUNNER_WIN32_WINDOW\x00'.codeUnits,
    );
    final window = _findWindow(name.address, nullptr);
    // Left, top, right and bottom.
    final outside = Int32List(4), inside = Int32List(4);
    _windowRect(window, outside.address);
    _clientRect(window, inside.address);
    final borderWidth = outside[2] - outside[0] - inside[2];
    final borderHeight = outside[3] - outside[1] - inside[3];
    // MINMAXINFO of Windows. Numbers 6 and 7 are the smallest width and height.
    final limits = Int32List(10);
    const getLimits = 0x24; // WM_GETMINMAXINFO
    _sendMessage(window, getLimits, 0, limits.address);
    return Size(
      (limits[6] - borderWidth) / pixelRatio,
      (limits[7] - borderHeight) / pixelRatio,
    );
  }
  final window = _gtkWindows().cast<Pointer<Void>>().value;
  final size = Int32List(2);
  _gtkSmallestSize(_gtkContent(window), size.address, nullptr);
  return Size(size[0].toDouble(), size[1].toDouble());
}

/// The name that macOS has for the look of the title bar.
String get macTitleBar {
  final look = _ask(_macWindow, _selector('effectiveAppearance'));
  final name = _ask(look, _selector('name'));
  final letters = _ask(name, _selector('UTF8String')).cast<Uint8>();
  return utf8.decode([for (var i = 0; letters[i] != 0; i++) letters[i]]);
}

/// NSApplication.shared.windows.first, in Swift.
Pointer<Void> get _macWindow {
  final type = _class(utf8.encode('NSApplication\x00').address);
  final app = _ask(type, _selector('sharedApplication'));
  return _ask(_ask(app, _selector('windows')), _selector('firstObject'));
}

Pointer<Void> _selector(String name) =>
    _registerName(utf8.encode('$name\x00').address);

// macOS: objc_msgSend(object, selector) is object.selector() in Java.
final class _NSSize extends Struct {
  @Double()
  external double width;
  @Double()
  external double height;
}

@Native<Pointer<Void> Function(Pointer<Uint8>)>(
  symbol: 'objc_getClass',
  isLeaf: true,
)
external Pointer<Void> _class(Pointer<Uint8> name);

@Native<Pointer<Void> Function(Pointer<Uint8>)>(
  symbol: 'sel_registerName',
  isLeaf: true,
)
external Pointer<Void> _registerName(Pointer<Uint8> name);

@Native<Pointer<Void> Function(Pointer<Void>, Pointer<Void>)>(
  symbol: 'objc_msgSend',
)
external Pointer<Void> _ask(Pointer<Void> object, Pointer<Void> selector);

@Native<_NSSize Function(Pointer<Void>, Pointer<Void>)>(symbol: 'objc_msgSend')
external _NSSize _askSize(Pointer<Void> object, Pointer<Void> selector);

// Windows.
@Native<Pointer<Void> Function(Pointer<Uint16>, Pointer<Void>)>(
  symbol: 'FindWindowW',
  isLeaf: true,
)
external Pointer<Void> _findWindow(Pointer<Uint16> type, Pointer<Void> title);

@Native<Int32 Function(Pointer<Void>, Pointer<Int32>)>(
  symbol: 'GetWindowRect',
  isLeaf: true,
)
external int _windowRect(Pointer<Void> window, Pointer<Int32> result);

@Native<Int32 Function(Pointer<Void>, Pointer<Int32>)>(
  symbol: 'GetClientRect',
  isLeaf: true,
)
external int _clientRect(Pointer<Void> window, Pointer<Int32> result);

@Native<IntPtr Function(Pointer<Void>, Uint32, IntPtr, Pointer<Int32>)>(
  symbol: 'SendMessageW',
  isLeaf: true,
)
external int _sendMessage(
  Pointer<Void> window,
  int message,
  int unused,
  Pointer<Int32> result,
);

// Linux.
@Native<Pointer<Void> Function()>(symbol: 'gtk_window_list_toplevels')
external Pointer<Void> _gtkWindows();

@Native<Pointer<Void> Function(Pointer<Void>)>(symbol: 'gtk_bin_get_child')
external Pointer<Void> _gtkContent(Pointer<Void> window);

@Native<Void Function(Pointer<Void>, Pointer<Int32>, Pointer<Void>)>(
  symbol: 'gtk_widget_get_preferred_size',
  isLeaf: true,
)
external void _gtkSmallestSize(
  Pointer<Void> widget,
  Pointer<Int32> smallest,
  Pointer<Void> unused,
);
