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
  Future<void> insertWithoutKey(String text) async {
    _readAnswers();
    await _send(insert(text)(this));
  }

  /// The line of text with the cursor, as the engine knows it.
  String get line {
    _readAnswers();
    return _text;
  }

  /// Only the first half of [press].
  Future<void> pressDown(LogicalKeyboardKey key, List<MacCall> calls) async {
    final taken = await tester.sendKeyDownEvent(key, platform: 'macos');
    if (!taken && _readAnswers()) {
      // Both messages of one key are on their way before the app answers.
      final messages = [for (final call in calls) call(this)];
      for (final message in messages) {
        await _send(message);
      }
    }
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
      _marked = state.composing;
    }
    _answersRead = log.length;
    return tester.testTextInput.hasAnyClients;
  }

  MethodCall _replace(TextRange old, String text, {bool mark = false}) {
    final before = _text;
    _text = old.textBefore(before) + text + old.textAfter(before);
    _start = _end = old.start + text.length;
    _marked = mark ? TextRange(start: old.start, end: _end) : TextRange.empty;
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
