import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class FullscreenCameraPreview extends StatelessWidget {
  const FullscreenCameraPreview({super.key, required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    var scale = size.aspectRatio * controller.value.aspectRatio;
    if (scale < 1) {
      scale = 1 / scale;
    }

    return ClipRect(
      child: Transform.scale(
        scale: scale,
        child: Center(child: CameraPreview(controller)),
      ),
    );
  }
}
