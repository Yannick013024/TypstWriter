import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'image_difference.dart';

void main() {
  test('the numbers of two images of 40 x 40 pixels', () async {
    final white = await _image([]);
    // One edge that moved by a pixel, and a square of 10 x 10 in the last block.
    final before = await _image([const Rect.fromLTWH(5, 0, 1, 20)]);
    final after = await _image([
      const Rect.fromLTWH(6, 0, 1, 20),
      const Rect.fromLTWH(25, 25, 10, 10),
    ]);
    expect(await describeDifference(white, white), contains('>0: 0.000%'));
    expect(
      await describeDifference(after, before),
      // 2 x 20 + 100 of the 1600 pixels. All black (0) instead of white (255).
      'Different pixels: >0: 8.750%, >8: 8.750%, >16: 8.750%, >32: 8.750%, '
      '>64: 8.750%, >96: 8.750%, >128: 8.750%\n'
      'Different from every pixel next to it: >0: 6.250%, >8: 6.250%, '
      '>16: 6.250%, >32: 6.250%, >64: 6.250%, >96: 6.250%, >128: 6.250%\n'
      'Blocks with the largest difference of the average colour: 63, 0, 0, 0\n'
      'Blocks with the most pixels >32, in %: 25, 10, 0, 0',
    );
  });
}

/// A white image with these black parts, as the file that the tests compare.
Future<Uint8List> _image(List<Rect> parts) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
  for (final part in parts) {
    canvas.drawRect(part, Paint()..isAntiAlias = false);
  }
  final image = await recorder.endRecording().toImage(40, 40);
  final file = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  return file!.buffer.asUint8List();
}
