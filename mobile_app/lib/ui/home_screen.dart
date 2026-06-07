import 'dart:typed_data';

import 'package:dental_ai_mobile/domain/model_constants.dart';
import 'package:dental_ai_mobile/domain/segmentation_result.dart';
import 'package:dental_ai_mobile/ml/dental_segmentation_service.dart';
import 'package:dental_ai_mobile/ui/live_camera_screen.dart';
import 'package:dental_ai_mobile/ui/widgets/image_panel.dart';
import 'package:dental_ai_mobile/ui/widgets/threshold_panel.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.segmentationService});

  final DentalSegmentationService segmentationService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();
  double _threshold = ModelConstants.defaultThreshold;
  SegmentationResult? _result;
  Uint8List? _lastImageBytes;
  bool _busy = false;

  @override
  void dispose() {
    widget.segmentationService.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _busy = true);

    final picked = await _picker.pickImage(
      source: source,
      imageQuality: ModelConstants.captureImageQuality,
      maxWidth: ModelConstants.captureMaxWidth,
    );
    if (picked == null) {
      setState(() => _busy = false);
      return;
    }

    final bytes = await picked.readAsBytes();
    setState(() => _lastImageBytes = bytes);
    await _runImage(bytes);
  }

  Future<void> _applyThreshold(double threshold) async {
    setState(() => _threshold = threshold);
    final bytes = _lastImageBytes;
    if (bytes != null && _result != null) {
      await _runImage(bytes);
    }
  }

  Future<void> _runImage(Uint8List bytes) async {
    setState(() => _busy = true);

    final result = await widget.segmentationService.runOnImage(
      imageBytes: bytes,
      threshold: _threshold,
    );
    setState(() {
      _result = result;
      _busy = false;
    });
  }

  Future<void> _openLiveCamera() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LiveCameraScreen(
          threshold: _threshold,
          segmentationService: widget.segmentationService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DentalAI Mobile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Pick image'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Camera'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _openLiveCamera,
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Live camera'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ImagePanel(result: _result),
            const SizedBox(height: 12),
            ThresholdPanel(threshold: _threshold, onChanged: _applyThreshold),
          ],
        ),
      ),
    );
  }
}
