class ModelConstants {
  const ModelConstants._();

  static const assetPath =
      'assets/models/e05_ultra_large_unet_512_focal_tversky_fp16_frozen.tflite';
  static const inputSize = 512;
  static const captureMaxWidth = 1024.0;
  static const captureImageQuality = 92;
  static const maskOverlayAlpha = 0.48;
  static const thresholdPresets = <double>[0.2, 0.5, 0.7];
  static const defaultThreshold = 0.7;
  static const minComponentArea = 30;
  static const inputShape = <int>[1, inputSize, inputSize, 3];
  static const outputShape = <int>[1, inputSize, inputSize, 1];
}
