import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

const _block = 20;
const _allowed = 24;

/// Says where [image] differs too much from [approved], or null if it does not.
///
/// Compares the average colour of blocks of 20 x 20 pixels, for red, green and
/// blue apart. That average hardly depends on how the edges of letters are drawn,
/// but does change a lot if a button is missing. The blocks always start at the
/// top left, so a small part counts less if it lies over the edge of a block.
Future<String?> findDifference(Uint8List image, Uint8List approved) async {
  final (a, aBytes) = await _read(image);
  final (b, bBytes) = await _read(approved);
  final size = '${a.width} x ${a.height}';
  final approvedSize = '${b.width} x ${b.height}';
  if (size != approvedSize) {
    return 'The image is $size pixels instead of $approvedSize.';
  }

  var most = 0.0;
  var place = '';
  for (var top = 0; top < a.height; top += _block) {
    for (var left = 0; left < a.width; left += _block) {
      final right = min(left + _block, a.width);
      final bottom = min(top + _block, a.height);
      for (var colour = 0; colour < 3; colour++) {
        var sum = 0;
        for (var y = top; y < bottom; y++) {
          for (var x = left; x < right; x++) {
            final i = (y * a.width + x) * 4 + colour;
            sum += aBytes.getUint8(i) - bBytes.getUint8(i);
          }
        }
        final average = sum.abs() / ((right - left) * (bottom - top));
        if (average > most) {
          most = average;
          place = '$left, $top';
        }
      }
    }
  }
  if (most <= _allowed) return null;
  return 'The average colour of the $_block x $_block pixels at $place differs '
      'by ${most.toStringAsFixed(1)} of 255. At most $_allowed is allowed.';
}

/// The size and the pixels of an image file, 4 bytes per pixel.
Future<(Image, ByteData)> _read(Uint8List file) async {
  final codec = await instantiateImageCodec(file);
  final image = (await codec.getNextFrame()).image;
  return (image, (await image.toByteData())!);
}
