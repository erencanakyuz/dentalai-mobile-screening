import 'dart:typed_data';

import 'package:dental_ai_mobile/ml/image_preprocessor.dart';
import 'package:image/image.dart' as img;

class Yuv420Plane {
  const Yuv420Plane({
    required this.bytes,
    required this.bytesPerRow,
    required this.bytesPerPixel,
  });

  final Uint8List bytes;
  final int bytesPerRow;
  final int bytesPerPixel;
}

class Yuv420Frame {
  const Yuv420Frame({
    required this.width,
    required this.height,
    required this.rotationDegrees,
    required this.planes,
  });

  final int width;
  final int height;
  final int rotationDegrees;
  final List<Yuv420Plane> planes;
}

class CameraFramePreprocessor {
  const CameraFramePreprocessor._();

  static PreparedImage prepareForModel({
    required Yuv420Frame frame,
    required int inputSize,
  }) {
    final rgb = _convertYuv420ToRgb(frame);
    final oriented = _rotateRightAngle(rgb, frame.rotationDegrees);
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

  static img.Image _convertYuv420ToRgb(Yuv420Frame frame) {
    final yPlane = frame.planes[0];
    final uPlane = frame.planes[1];
    final vPlane = frame.planes[2];
    final output = img.Image(width: frame.width, height: frame.height);

    for (var y = 0; y < frame.height; y++) {
      final yRow = y * yPlane.bytesPerRow;
      final uvRow = (y >> 1) * uPlane.bytesPerRow;

      for (var x = 0; x < frame.width; x++) {
        final yValue = yPlane.bytes[yRow + x * yPlane.bytesPerPixel];
        final uvIndex = uvRow + (x >> 1) * uPlane.bytesPerPixel;
        final uValue = uPlane.bytes[uvIndex];
        final vValue = vPlane.bytes[uvIndex];

        final u = uValue - 128;
        final v = vValue - 128;
        final r = _clampByte(yValue + 1.402 * v);
        final g = _clampByte(yValue - 0.344136 * u - 0.714136 * v);
        final b = _clampByte(yValue + 1.772 * u);
        output.setPixelRgb(x, y, r, g, b);
      }
    }

    return output;
  }

  static img.Image _rotateRightAngle(img.Image image, int degrees) {
    final normalized = degrees % 360;
    if (normalized == 0) {
      return image;
    }
    if (normalized == 90 || normalized == -270) {
      return img.copyRotate(image, angle: 90);
    }
    if (normalized == 180 || normalized == -180) {
      return img.copyRotate(image, angle: 180);
    }
    if (normalized == 270 || normalized == -90) {
      return img.copyRotate(image, angle: 270);
    }
    return image;
  }

  static int _clampByte(num value) {
    return value.round().clamp(0, 255);
  }
}
