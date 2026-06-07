import 'dart:collection';
import 'dart:typed_data';
//probability mask -> binary mask -> red overlay/mask PNG
import 'package:image/image.dart' as img;

class PostProcessedMask {
  const PostProcessedMask({required this.mask, required this.maskAreaRatio});

  final List<bool> mask;
  final double maskAreaRatio;
}

class MaskPostProcessor {
  PostProcessedMask process({
    required List<double> probabilities,
    required int width,
    required int height,
    required double threshold,
    required int minComponentArea,
  }) {
    final total = width * height;
    final initial = List<bool>.generate(
      total, //apply threshold
      (index) => probabilities[index] > threshold,
    );
    final kept = List<bool>.filled(total, false);
    final visited = List<bool>.filled(total, false);
    var activePixels = 0;

    for (var index = 0; index < total; index++) {
      if (!initial[index] || visited[index]) {
        continue;
      }

      final component = _collectComponent(
        start: index,
        initial: initial,
        visited: visited,
        width: width,
        height: height,
      );

      if (component.length >= minComponentArea) {
        activePixels += component.length;
        for (final componentIndex in component) {
          kept[componentIndex] = true;
        }
      }
    }

    return PostProcessedMask(mask: kept, maskAreaRatio: activePixels / total);
  }

  Uint8List renderOverlayPng({
    required img.Image base,
    required List<bool> mask,
    required int width,
    required int height,
    required double opacity,
  }) {
    final overlay = img.Image.from(base);
    final alpha = opacity.clamp(0, 1).toDouble();
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = y * width + x;
        if (!mask[index]) {
          continue;
        }

        final pixel = overlay.getPixel(x, y);
        final r = _blend(pixel.r, 255, alpha);
        final g = _blend(pixel.g, 0, alpha);
        final b = _blend(pixel.b, 0, alpha);
        overlay.setPixelRgb(x, y, r, g, b);
      }
    }

    return Uint8List.fromList(img.encodePng(overlay));
  }

  Uint8List renderMaskPng({
    required List<bool> mask,
    required int width,
    required int height,
    required double opacity,
  }) {
    final overlay = img.Image(width: width, height: height, numChannels: 4);
    final alpha = (opacity.clamp(0, 1) * 255).round();
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = y * width + x;
        if (mask[index]) {
          overlay.setPixelRgba(x, y, 255, 0, 0, alpha);
        } else {
          overlay.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }
    }

    return Uint8List.fromList(img.encodePng(overlay));
  }

  List<int> _collectComponent({
    required int start, //BFS //check up left all 4 way if suspicious
    required List<bool> initial,
    required List<bool> visited,
    required int width,
    required int height,
  }) {
    final component = <int>[];
    final queue = Queue<int>()..add(start);
    visited[start] = true;

    while (queue.isNotEmpty) {
      final index = queue.removeFirst();
      component.add(index);
      final x = index % width;
      final y = index ~/ width;

      void visit(int nx, int ny) {
        if (nx < 0 || nx >= width || ny < 0 || ny >= height) {
          return;
        }
        final next = ny * width + nx;
        if (!initial[next] || visited[next]) {
          return;
        }
        visited[next] = true;
        queue.add(next);
      }

      visit(x - 1, y);
      visit(x + 1, y);
      visit(x, y - 1);
      visit(x, y + 1);
    }

    return component;
  }

  int _blend(num source, int target, double alpha) {
    return (source * (1 - alpha) + target * alpha).round().clamp(0, 255);
  }
}
