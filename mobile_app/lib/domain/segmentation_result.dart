import 'dart:typed_data';

class SegmentationResult {
  const SegmentationResult({
    required this.overlayPngBytes,
    required this.maskPngBytes,
  });

  final Uint8List overlayPngBytes;
  final Uint8List maskPngBytes;
}
