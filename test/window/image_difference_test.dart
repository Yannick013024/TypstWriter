import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'image_difference.dart';

void main() {
  group('two images of 40 x 40 pixels', () {
    const last = Rect.fromLTWH(20, 20, 20, 20);
    test('24 of 255 in a block is allowed', () async {
      final image = await _image(last, const Color(0xFF181818));
      expect(await findDifference(image, await _black), null);
    });
    test('25 in one colour of one block is too much, both ways', () async {
      final image = await _image(last, const Color(0xFF001900));
      const message =
          'The average colour of the 20 x 20 pixels at 20, 20 differs by '
          '25.0 of 255. At most 24 is allowed.';
      expect(await findDifference(image, await _black), message);
      expect(await findDifference(await _black, image), message);
    });
    test('a small part counts for its share of the block', () async {
      // 10 x 10 of the 20 x 20 pixels.
      const part = Rect.fromLTWH(25, 5, 10, 10);
      final image = await _image(part, const Color(0xFFFFFFFF));
      expect(
        await findDifference(image, await _black),
        contains('at 20, 0 differs by 63.8 of 255'),
      );
    });
    test('another size is always too different', () async {
      final wide = await _image(Rect.zero, _none, width: 41);
      expect(
        await findDifference(wide, await _black),
        'The image is 41 x 40 pixels instead of 40 x 40.',
      );
    });
  });

  // If the gear or the menu moves to another place, these also tell whether the
  // blocks still notice it.
  for (final mode in const ['light', 'dark']) {
    group('R-016: in the approved images, $mode,', () {
      for (final name in const ['window', 'menu', 'dialog']) {
        test('a missing gear is noticed in $name', () async {
          final approved = await _approved('${name}_$mode');
          const gear = Rect.fromLTRB(944, 20, 968, 44);
          final image = await _without(gear, approved);
          expect(await findDifference(image, approved), isNotNull);
        });
      }

      test('a missing last line of the menu is noticed', () async {
        final approved = await _approved('menu_$mode');
        const line = Rect.fromLTRB(680, 468, 980, 530);
        // The page is behind the menu.
        final image = await _without(
          line,
          approved,
          like: const Offset(600, 500),
        );
        expect(await findDifference(image, approved), isNotNull);
      });

      // Windows and Linux draw the edges of letters differently. This is more
      // than that: everything lies a whole pixel to the right.
      for (final name in const ['window', 'menu', 'dialog', 'editor']) {
        test('other edges of letters are allowed in $name', () async {
          final approved = await _approved('${name}_$mode');
          final image = await _draw(approved, (canvas, image) {
            canvas.drawImage(image, const Offset(1, 0), Paint());
          });
          expect(image, isNot(approved));
          expect(await findDifference(image, approved), null);
        });
      }
    });
  }
}

const _none = Color(0x00000000);
final _black = _image(Rect.zero, _none);

/// A black image with one [part] in another colour, as the file that the tests
/// compare.
Future<Uint8List> _image(Rect part, Color colour, {int width = 40}) {
  final recorder = PictureRecorder();
  Canvas(recorder)
    ..drawColor(const Color(0xFF000000), BlendMode.src)
    ..drawRect(part, Paint()..color = colour);
  return _file(recorder.endRecording(), width, 40);
}

Future<Uint8List> _approved(String name) =>
    File('test/window/images/$name.png').readAsBytes();

/// [part] of the image gets the colour of the pixel [like], or else that of its
/// own top left corner.
Future<Uint8List> _without(Rect part, Uint8List file, {Offset? like}) =>
    _draw(file, (canvas, image) {
      final pixel = (like ?? part.topLeft) & const Size(1, 1);
      canvas.drawImageRect(image, pixel, part, Paint());
    });

Future<Uint8List> _draw(
  Uint8List file,
  void Function(Canvas canvas, Image image) change,
) async {
  final codec = await instantiateImageCodec(file);
  final image = (await codec.getNextFrame()).image;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..drawImage(image, Offset.zero, Paint());
  change(canvas, image);
  return _file(recorder.endRecording(), image.width, image.height);
}

Future<Uint8List> _file(Picture picture, int width, int height) async {
  final image = await picture.toImage(width, height);
  final file = await image.toByteData(format: ImageByteFormat.png);
  return file!.buffer.asUint8List();
}
