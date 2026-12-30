import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Types like a Mac: it sends the app the same messages as Flutter's macOS
/// engine, in the same order.
///
/// A key first reaches the app as a key press. Only if no shortcut takes it,
/// macOS turns it into text and calls `insertText`, or `setMarkedText` for an
/// accent that still waits for its letter. The engine keeps its own copy of the
/// text and tells the app what changed in it. This class does the same as
/// `FlutterTextInputPlugin.mm` and `text_input_model.cc` in Flutter 3.50.4.
class MacKeyboard {
  MacKeyboard(this.tester);

  final WidgetTester tester;
  String _text = '';
  int _start = 0, _end = 0;
  TextRange _marked = TextRange.empty;
  int _answersRead = 0, _textField = 0;

  /// The accent that waits in macOS itself. [_marked] is what the engine thinks.
  String? _waiting;

  /// Presses keys that each give one ordinary letter.
  Future<void> type(String letters) async {
    for (final letter in letters.characters) {
      await press(null, [insert(letter)]);
    }
  }

  /// Presses and releases one key, and shows the result. [calls] is what macOS
  /// does if no shortcut takes the key.
  Future<void> press(
    LogicalKeyboardKey? key, [
    List<MacCall> calls = const [],
  ]) async {
    // Which key makes a letter depends on the layout. The app gets the letter
    // from the text messages, so any key without a shortcut will do.
    key ??= LogicalKeyboardKey.keyE;
    await pressDown(key, calls);
    await tester.sendKeyUpEvent(key, platform: 'macos');
    await tester.pump();
  }

  /// For example a choice from the list of symbols of macOS.
  Future<void> insertWithoutKey(String text) => call([insert(text)]);

  /// All messages are on their way before the app answers the first one.
  /// [frames]: the app draws after every message.
  Future<void> call(List<MacCall> calls, {bool frames = false}) async {
    _readAnswers();
    for (final message in [for (final call in calls) call(this)]) {
      await _send(message);
      if (frames) await tester.pump();
    }
  }

  /// The line of text with the cursor, as the engine knows it.
  String get line {
    _readAnswers();
    return _text;
  }

  /// Types with the U.S. International layout. macOS decides what each key gives,
  /// so an accent that macOS forgot does not come back. [oneMessage]: a waiting
  /// accent and the next letter come together. [fast]: a key goes down before the
  /// one in front of it is up. [numberPad]: digits, + and - come from there.
  Future<void> typeOnMac(
    String keys, {
    bool oneMessage = false,
    bool fast = false,
    bool numberPad = false,
  }) async {
    LogicalKeyboardKey? down;
    Future<void> release() async {
      if (down != null) await tester.sendKeyUpEvent(down!, platform: 'macos');
      down = null;
    }

    for (final letter in keys.characters) {
      final (key, shift) = _keyFor(letter, numberPad);
      final last = down;
      if (shift) {
        await tester.sendKeyDownEvent(_shift, platform: 'macos');
      }
      if (last == key) await release(); // The same key twice.
      await _pressDown(key, () => _callsFor(letter, oneMessage));
      if (last != key) await release();
      down = key;
      if (shift) await tester.sendKeyUpEvent(_shift, platform: 'macos');
      if (!fast) await release();
      await tester.pump();
    }
    await release();
    await tester.pump();
  }

  static const _shift = LogicalKeyboardKey.shiftLeft;

  /// The key on a U.S. keyboard, and whether Shift is needed.
  (LogicalKeyboardKey, bool) _keyFor(String letter, bool numberPad) {
    LogicalKeyboardKey find(int id) => LogicalKeyboardKey.findKeyByKeyId(id)!;
    if (numberPad && RegExp('[0-9+-]').hasMatch(letter)) {
      // Flutter's numbers for these keys end with the code of the letter.
      return (find(0x00200000200 + letter.codeUnitAt(0)), false);
    }
    if (letter == "'" || letter == '"') {
      return (LogicalKeyboardKey.quote, letter == '"');
    }
    const plain = r'`1234567890-=[]\;,./', shifted = r'~!@#$%^&*()_+{}|:<>?';
    final at = shifted.indexOf(letter);
    if (at >= 0) return (find(plain.codeUnitAt(at)), true);
    final lower = letter.toLowerCase();
    return (find(lower.codeUnitAt(0)), lower != letter);
  }

  List<MacCall> _callsFor(String key, bool oneMessage) {
    // From the layout file of macOS. The accents of ^ and ~ only look like them.
    const accents = {'^': 'ˆ', '~': '˜', "'": "'", '"': '"', '`': '`'};
    const letters = {"'e": 'é', '"e': 'ë', '`a': 'à', 'ˆe': 'ê', '˜n': 'ñ'};
    const withSpace = {'ˆ': '^', '˜': '~'};
    final waiting = _waiting, accent = accents[key];
    if (waiting == null) return [accent == null ? insert(key) : mark(accent)];
    if (letters['$waiting$key'] case final letter?) return [insert(letter)];
    if (key == ' ') return [insert(withSpace[waiting] ?? waiting)];
    if (accent != null) return [insert(waiting), mark(accent)];
    if (oneMessage) return [insert('$waiting$key')];
    return [insert(waiting), insert(key)];
  }

  /// Only the first half of [press].
  Future<void> pressDown(LogicalKeyboardKey key, List<MacCall> calls) =>
      _pressDown(key, () => calls);

  Future<void> _pressDown(
    LogicalKeyboardKey key,
    List<MacCall> Function() calls,
  ) async {
    final taken = await tester.sendKeyDownEvent(key, platform: 'macos');
    if (!taken && _readAnswers()) await call(calls());
  }

  /// Takes over what the app answered since the last key, like the engine. An
  /// app that agrees with the engine sends nothing. False without a text field.
  bool _readAnswers() {
    final log = tester.testTextInput.log;
    for (final call in log.skip(_answersRead)) {
      if (call.method == 'TextInput.setClient') {
        _textField = (call.arguments as List<dynamic>).first as int;
      }
      if (call.method != 'TextInput.setEditingState') continue;
      final state = TextEditingValue.fromJSON(
        call.arguments as Map<String, dynamic>,
      );
      _text = state.text;
      _start = state.selection.start;
      _end = state.selection.end;
      // `setEditingState` in the engine: macOS then forgets its accent, also if
      // the next answer says that something waits.
      final wasWaiting = _marked.isValid && !_marked.isCollapsed;
      _marked = state.composing;
      if (wasWaiting && !_marked.isValid) _waiting = null;
    }
    _answersRead = log.length;
    return tester.testTextInput.hasAnyClients;
  }

  MethodCall _replace(TextRange old, String text, {bool mark = false}) {
    final before = _text;
    _text = old.textBefore(before) + text + old.textAfter(before);
    _start = _end = old.start + text.length;
    _marked = mark ? TextRange(start: old.start, end: _end) : TextRange.empty;
    _waiting = mark ? text : null;
    return _message('updateEditingStateWithDeltas', {
      'deltas': [
        {
          'oldText': before,
          'deltaText': text,
          'deltaStart': old.start,
          'deltaEnd': old.end,
          'selectionBase': _start,
          'selectionExtent': _end,
          'selectionAffinity': 'TextAffinity.downstream',
          'selectionIsDirectional': false,
          'composingBase': _marked.start,
          'composingExtent': _marked.end,
        },
      ],
    });
  }

  TextRange get _target =>
      _marked.isValid ? _marked : TextRange(start: _start, end: _end);

  MethodCall _message(String name, Object content) =>
      MethodCall('TextInputClient.$name', [_textField, content]);

  Future<void> _send(MethodCall message) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.textInput.name,
        SystemChannels.textInput.codec.encodeMethodCall(message),
        (_) {},
      );
}

/// Someone may click another window during a test in the real app. After this the
/// editor keeps the keyboard.
void keepKeyboard() {
  PlatformDispatcher.instance.onViewFocusChange = (_) {};
  SystemChannels.lifecycle.setMessageHandler((_) async => null);
}

/// A call that macOS makes to a text field. It gives the message for the app.
typedef MacCall = MethodCall Function(MacKeyboard keyboard);

/// Final text. It replaces an accent that was waiting.
MacCall insert(String text) =>
    (keyboard) => keyboard._replace(keyboard._target, text);

/// An accent that waits for its letter.
MacCall mark(String accent) =>
    (keyboard) => keyboard._replace(keyboard._target, accent, mark: true);

/// Final text that replaces [letters] in front of the cursor. macOS does this if
/// the user holds a key and chooses another letter.
MacCall replace(int letters, String text) =>
    (keyboard) => keyboard._replace(
      TextRange(start: keyboard._end - letters, end: keyboard._end),
      text,
    );

/// Any other key, such as `deleteBackward:`. The text does not change yet, the
/// app must do that.
MacCall command(String name) =>
    (keyboard) => name == 'insertNewline:'
    ? keyboard._message('performAction', 'TextInputAction.newline')
    : keyboard._message('performSelectors', [name]);
