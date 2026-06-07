import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:dental_ai_mobile/domain/segmentation_result.dart';
import 'package:dental_ai_mobile/ml/dental_segmentation_service.dart';
import 'package:dental_ai_mobile/ml/live_camera_frame.dart';
import 'package:dental_ai_mobile/services/live_inference_throttle.dart';
import 'package:dental_ai_mobile/ui/widgets/fullscreen_camera_preview.dart';
import 'package:flutter/material.dart';

class LiveCameraScreen extends StatefulWidget {
  const LiveCameraScreen({
    super.key,
    required this.threshold,
    required this.segmentationService,
  });

  static const targetCameraFps = 30;
  static const updateInterval = Duration(milliseconds: 2500);

  final double threshold;
  final DentalSegmentationService segmentationService;

  @override
  State<LiveCameraScreen> createState() => _LiveCameraScreenState();
}

class _LiveCameraScreenState extends State<LiveCameraScreen> {
  final _throttle = LiveInferenceThrottle(
    minInterval: LiveCameraScreen.updateInterval,
  );

  CameraController? _controller;
  SegmentationResult? _result;
  bool _initializing = true;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    setState(() => _initializing = true);

    final cameras = await availableCameras();
    final camera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      camera,
      ResolutionPreset.low,
      enableAudio: false,
      fps: LiveCameraScreen.targetCameraFps,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await controller.initialize();
    await controller.setFlashMode(FlashMode.off);
    await controller.setFocusMode(FocusMode.auto);
    await controller.setExposureMode(ExposureMode.auto);

    setState(() {
      _controller = controller;
      _initializing = false;
    });
    await controller.startImageStream(_handleCameraImage);
  }

  Future<void> _handleCameraImage(CameraImage image) async {
    if (!_throttle.tryStart()) {
      return;
    }

    final frame = _toYuv420Frame(
      image: image,
      rotationDegrees: _controller!.description.sensorOrientation,
    );
    final result = await widget.segmentationService.runOnCameraFrame(
      frame: frame,
      threshold: widget.threshold,
    );

    setState(() => _result = result);
    _throttle.markComplete();
  }

  Yuv420Frame _toYuv420Frame({
    required CameraImage image,
    required int rotationDegrees,
  }) {
    return Yuv420Frame(
      width: image.width,
      height: image.height,
      rotationDegrees: rotationDegrees,
      planes: image.planes
          .map(
            (plane) => Yuv420Plane(
              bytes: Uint8List.fromList(plane.bytes),
              bytesPerRow: plane.bytesPerRow,
              bytesPerPixel: plane.bytesPerPixel ?? 1,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Live camera')),
      body: _initializing
          ? const Center(child: Text('Opening camera...'))
          : Stack(
              fit: StackFit.expand,
              children: <Widget>[
                FullscreenCameraPreview(controller: controller!),
                if (_result != null)
                  IgnorePointer(
                    child: Image.memory(
                      _result!.maskPngBytes,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
                  ),
              ],
            ),
    );
  }
}
