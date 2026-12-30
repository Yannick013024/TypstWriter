import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

/// How the images differ, to choose a good limit with. The tests do not use it to
/// pass or fail.
///
/// A difference is that of the colour channel (red, green or blue) that differs
/// most, from 0 to 255. "Next to it": compared with the most similar one of the
/// 9 pixels around the same place, so a moved edge of a letter counts less.
/// "Block": 20 x 20 pixels. The average colour of a block hardly depends on how
/// the edges of the letters are drawn.
Future<String> describeDifference(Uint8List image, Uint8List golden) async {
  final a = await _Pixels.read(image), b = await _Pixels.read(golden);
  if (a.width != b.width || a.height != b.height) return 'Different sizes';

  const amounts = [0, 8, 16, 32, 64, 96, 128];
  final all = List.filled(amounts.length, 0);
  final nextTo = List.filled(amounts.length, 0);
  final blockAverages = <int>[], blockCounts = <int>[];
  for (var top = 0; top < a.height; top += _block) {
    for (var left = 0; left < a.width; left += _block) {
      final right = min(left + _block, a.width);
      final bottom = min(top + _block, a.height);
      final sums = [0, 0, 0];
      var count = 0;
      for (var y = top; y < bottom; y++) {
        for (var x = left; x < right; x++) {
          for (var channel = 0; channel < 3; channel++) {
            sums[channel] += a.at(x, y, channel) - b.at(x, y, channel);
          }
          final difference = a.difference(x, y, b, x, y);
          if (difference == 0) continue;
          final near = max(a.nearest(x, y, b), b.nearest(x, y, a));
          if (difference > 32) count++;
          for (final (i, amount) in amounts.indexed) {
            if (difference > amount) all[i]++;
            if (near > amount) nextTo[i]++;
          }
        }
      }
      final pixels = (right - left) * (bottom - top);
      blockAverages.add(sums.map((sum) => sum.abs()).reduce(max) ~/ pixels);
      blockCounts.add(100 * count ~/ pixels);
    }
  }

  String percentages(List<int> counts) => [
    for (final (i, amount) in amounts.indexed)
      '>$amount: ${(100 * counts[i] / (a.width * a.height)).toStringAsFixed(3)}%',
  ].join(', ');
  String largest(List<int> values) =>
      (values..sort((a, b) => b - a)).take(5).join(', ');
  return 'Different pixels: ${percentages(all)}\n'
      'Different from every pixel next to it: ${percentages(nextTo)}\n'
      'Blocks with the largest difference of the average colour: '
      '${largest(blockAverages)}\n'
      'Blocks with the most pixels >32, in %: ${largest(blockCounts)}';
}

const _block = 20;

class _Pixels {
  _Pixels(this.width, this.height, this._rgba);

  static Future<_Pixels> read(Uint8List png) async {
    final codec = await instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final bytes = (await image.toByteData())!;
    final pixels = _Pixels(image.width, image.height, bytes);
    image.dispose();
    codec.dispose();
    return pixels;
  }

  final int width;
  final int height;
  final ByteData _rgba;

  int at(int x, int y, int channel) =>
      _rgba.getUint8((y * width + x) * 4 + channel);

  int difference(int x, int y, _Pixels other, int otherX, int otherY) {
    var most = 0;
    for (var channel = 0; channel < 3; channel++) {
      most = max(
        most,
        (at(x, y, channel) - other.at(otherX, otherY, channel)).abs(),
      );
    }
    return most;
  }

  /// The smallest difference with the 9 pixels around this place in [other].
  int nearest(int x, int y, _Pixels other) {
    var least = 255;
    for (var i = max(0, x - 1); i <= min(width - 1, x + 1); i++) {
      for (var j = max(0, y - 1); j <= min(height - 1, y + 1); j++) {
        least = min(least, difference(x, y, other, i, j));
      }
    }
    return least;
  }
}

/// Notices nothing yet.
Future<String?> findDifference(Uint8List image, Uint8List approved) async =>
    null;
