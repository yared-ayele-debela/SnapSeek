import 'dart:typed_data';
import 'dart:ui' as ui;

abstract final class PerceptualHash {
  static const int width = 9;
  static const int height = 8;

  static Future<int?> calculate(Uint8List encodedImage) async {
    final codec = await ui.instantiateImageCodec(
      encodedImage,
      targetWidth: 48,
      targetHeight: 48,
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawImageRect(
          frame.image,
          ui.Rect.fromLTWH(
            0,
            0,
            frame.image.width.toDouble(),
            frame.image.height.toDouble(),
          ),
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        final resizedImage = await recorder.endRecording().toImage(
          width,
          height,
        );
        try {
          final rgba = await resizedImage.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          if (rgba == null) {
            return null;
          }

          final grayscale = List<int>.generate(width * height, (index) {
            final offset = index * 4;
            final red = rgba.getUint8(offset);
            final green = rgba.getUint8(offset + 1);
            final blue = rgba.getUint8(offset + 2);
            return (299 * red + 587 * green + 114 * blue) ~/ 1000;
          });
          return fromGrayscalePixels(grayscale);
        } finally {
          resizedImage.dispose();
        }
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  static int fromGrayscalePixels(List<int> pixels) {
    if (pixels.length != width * height) {
      throw ArgumentError.value(
        pixels.length,
        'pixels.length',
        'Expected ${width * height} grayscale pixel values.',
      );
    }

    var hash = 0;
    var bit = 0;
    for (var row = 0; row < height; row++) {
      for (var column = 0; column < width - 1; column++) {
        if (pixels[row * width + column] > pixels[row * width + column + 1]) {
          hash |= 1 << bit;
        }
        bit++;
      }
    }
    return hash;
  }

  static int hammingDistance(int first, int second) {
    var differentBits = first ^ second;
    var distance = 0;
    while (differentBits != 0) {
      differentBits &= differentBits - 1;
      distance++;
    }
    return distance;
  }
}
