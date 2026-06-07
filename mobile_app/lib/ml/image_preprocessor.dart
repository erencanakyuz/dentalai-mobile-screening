import 'dart:typed_data';

import 'package:image/image.dart' as img;

class PreparedImage {
  const PreparedImage({required this.input, required this.previewImage});

  final List<double> input;
  final img.Image previewImage;
}

class ImagePreprocessor {
  const ImagePreprocessor._();

  static PreparedImage prepareForModel({
    required Uint8List imageBytes,
    required int inputSize,
  }) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw const FormatException('Selected file is not a supported image.');
    }

    final oriented = img.bakeOrientation(decoded);
    final resized = img.copyResize(
      oriented,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );

    final input = Float32List(inputSize * inputSize * 3);
    final rgbBytes = resized.getBytes(order: img.ChannelOrder.rgb);
    for (var i = 0; i < rgbBytes.length; i++) {
      input[i] = rgbBytes[i] / 255.0;
    }

    return PreparedImage(input: input, previewImage: resized);
  }
}
