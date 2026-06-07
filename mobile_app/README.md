# DentalAI Mobile

Flutter Android prototype for running the current FP16 DentalAI segmentation model on device.

## Stack

- Flutter `3.41.7`, Dart `3.11.5`
- `tflite_flutter` for local TFLite inference
- `image_picker` for gallery/camera input
- `image` for deterministic 512x512 preprocessing and overlay rendering
- `camera` for the live-camera preview path

## Model

Asset path:

```text
assets/models/e05_ultra_large_unet_512_focal_tversky_fp16_frozen.tflite
```

Expected tensors:

```text
input:  float32 [1, 512, 512, 3] RGB 0..1
output: float32 [1, 512, 512, 1]
```

## Field Test Flow

1. Run on the Android phone.
2. Pick a dental image from gallery or camera.
3. Test thresholds `0.2`, `0.5`, and `0.7`.
4. Record preprocess, inference, postprocess, overlay, and total latency.
5. Collect runtime measurements from the device log output.

## Commands

```powershell
flutter pub get
flutter analyze
flutter build apk --debug
flutter install
```

For release-like device latency:

```powershell
flutter run --release
```
