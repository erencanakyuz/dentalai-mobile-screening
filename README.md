# DentalAI Mobile Screening

End-to-end graduation project for smartphone-based dental screening. The system segments suspicious regions in intraoral RGB images, exports the selected model to TensorFlow Lite, and runs the overlay workflow inside a Flutter Android app.

This is an engineering feasibility prototype, not a clinical diagnostic product.

<p align="center">
  <img src="assets/readme/app-flow.png" alt="DentalAI mobile app flow" width="820">
</p>

<p align="center">
  <img src="assets/readme/scan-result.png" alt="DentalAI scan result screen" width="330">
</p>

## What It Does

- Captures or selects a dental image on Android.
- Runs suspicious-region segmentation fully on device.
- Shows the predicted mask as an overlay on the original image.
- Lets the evaluator adjust threshold, minimum component area, and CPU/GPU backend.
- Reports preprocessing, inference, postprocessing, overlay, and total latency in the UI.
- Includes a sampled live-camera path for periodic overlay updates while the preview stays active.

## Core Stack

- **Model:** MobileNetV3-Large U-Net, binary suspicious-region segmentation.
- **Export:** FP16 frozen TensorFlow Lite model.
- **Mobile app:** Flutter, Dart, `tflite_flutter`, `camera`, `image_picker`.
- **Reference research:** SegFormer-B2 PC baseline under the same DentalAI binary task.
- **Dataset target:** DentalAI labels merged as `caries + cavity + crack -> suspicious`.

## Report Highlights

| Area | Result |
| --- | --- |
| Selected Android model | MobileNetV3-Large U-Net, 512 x 512 input, FP16 TFLite |
| Deployed model size | 7.24 MB |
| Release APK size | 49.53 MB |
| Device test | Samsung Galaxy A54 5G |
| Warm still-image pipeline | 1504 ms total, GPU delegate |
| Live camera preview | about 24-25 FPS, sampled segmentation updates |
| Live sampled segmentation | about 1.8 s per processed frame |

The mobile A/B series selected the `e05` large 512 px Focal Tversky configuration for Android export. It reached **0.295 Dice+**, **0.211 IoU+**, **0.705 hit-rate**, and **0.280 negative false-positive rate** in the report's locked evaluation.

A cleaner follow-up mobile run improved the positive-region side to **0.351 Dice+**, **0.257 IoU+**, and **0.750 hit-rate**, with a higher false-positive trade-off. The SegFormer-B2 PC reference reached **0.377 Dice+** and **0.788 hit-rate**, but also increased negative false positives, showing that model capacity alone does not solve the dataset trade-off.

## Repository Map

```text
mobile_app/        Flutter Android app and bundled TFLite model
desktop_app/       Earlier local desktop demo
ReportLatex/       Final report source and figures
ReportMain/        Report chapter drafts and notebook analysis
Graphs/            Evaluation plots and comparison figures
Diagrams/          System, training, and runtime diagrams
saved/, results/   Lightweight experiment summaries and metrics
```

## Run The Mobile App

```powershell
cd mobile_app
flutter pub get
flutter analyze
flutter build apk --debug
```

For device latency testing:

```powershell
flutter run --release
```

## Scope

The prototype is designed for awareness and project evaluation. It does not diagnose disease, grade severity, recommend treatment, or replace a dentist. The report documents remaining limitations around small masks, annotation noise, false positives, single-device latency, and real-world capture generalization.
