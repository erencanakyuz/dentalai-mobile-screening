import 'dart:io';

import 'package:dental_ai_mobile/domain/model_constants.dart';
import 'package:dental_ai_mobile/domain/segmentation_result.dart';
import 'package:dental_ai_mobile/ml/image_preprocessor.dart';
import 'package:dental_ai_mobile/ml/live_camera_frame.dart';
import 'package:dental_ai_mobile/ml/mask_post_processor.dart';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

enum _Backend { cpu, gpu }

class DentalSegmentationService {
  static const _stillImageThreads = 4;
  static const _liveCameraThreads = 2;

  final _postProcessor = MaskPostProcessor();

  Interpreter? _interpreter; //model keep
  IsolateInterpreter? _isolateInterpreter;
  Delegate? _delegate; //gpu keep
  _Backend? _loadedBackend;
  int? _loadedThreadCount;

  Future<SegmentationResult> runOnImage({
    required Uint8List imageBytes,
    required double threshold,
  }) async {
    final totalWatch = Stopwatch()..start();

    final preprocessWatch = Stopwatch()..start();
    final prepared = ImagePreprocessor.prepareForModel(
      imageBytes: imageBytes,
      inputSize: ModelConstants.inputSize,
    );
    preprocessWatch.stop();

    return _runPreparedImage(
      prepared: prepared,
      threshold: threshold,
      backend: _Backend.gpu,
      threadCount: _stillImageThreads,
      totalWatch: totalWatch,
      preprocessMs: preprocessWatch.elapsedMilliseconds,
    );
  }

  Future<SegmentationResult> runOnCameraFrame({
    required Yuv420Frame frame,
    required double threshold,
  }) async {
    final totalWatch = Stopwatch()..start();

    final preprocessWatch = Stopwatch()..start();
    final prepared = CameraFramePreprocessor.prepareForModel(
      frame: frame,
      inputSize: ModelConstants.inputSize,
    );
    preprocessWatch.stop();

    return _runPreparedImage(
      prepared: prepared,
      threshold: threshold,
      backend: _Backend.cpu,
      threadCount: _liveCameraThreads,
      totalWatch: totalWatch,
      preprocessMs: preprocessWatch.elapsedMilliseconds,
      renderOverlayPng: false,
    );
  }

  Future<SegmentationResult> _runPreparedImage({
    required PreparedImage prepared,
    required double threshold,
    required _Backend backend,
    required int threadCount,
    required Stopwatch totalWatch,
    required int preprocessMs,
    bool renderOverlayPng = true,
  }) async {
    var runtimeMs = 0;
    final runtimeWatch = Stopwatch()..start();
    await _ensureInterpreter(backend, threadCount);
    runtimeWatch.stop();
    runtimeMs += runtimeWatch.elapsedMilliseconds;

    final inferenceWatch = Stopwatch()..start();
    final input = prepared.input.reshape<double>(ModelConstants.inputShape);
    final output = List<double>.filled(
      ModelConstants.inputSize * ModelConstants.inputSize,
      0,
    ).reshape<double>(ModelConstants.outputShape);
    await _runInference(input, output);
    inferenceWatch.stop();

    final postprocessWatch = Stopwatch()..start();
    final probabilities = output.flatten<double>();
    final mask = _postProcessor.process(
      probabilities: probabilities,
      width: ModelConstants.inputSize,
      height: ModelConstants.inputSize,
      threshold: threshold,
      minComponentArea: ModelConstants.minComponentArea,
    );
    postprocessWatch.stop();

    final overlayWatch = Stopwatch()..start();
    final overlayPngBytes = renderOverlayPng
        ? _postProcessor.renderOverlayPng(
            base: prepared.previewImage,
            mask: mask.mask,
            width: ModelConstants.inputSize,
            height: ModelConstants.inputSize,
            opacity: ModelConstants.maskOverlayAlpha,
          )
        : Uint8List(0);
    final maskPngBytes = _postProcessor.renderMaskPng(
      mask: mask.mask,
      width: ModelConstants.inputSize,
      height: ModelConstants.inputSize,
      opacity: ModelConstants.maskOverlayAlpha,
    );
    overlayWatch.stop();
    totalWatch.stop();

    debugPrint(
      'DentalAI timing: total=${totalWatch.elapsedMilliseconds}ms, '
      'preprocess=${preprocessMs}ms, runtime=${runtimeMs}ms, '
      'inference=${inferenceWatch.elapsedMilliseconds}ms, '
      'postprocess=${postprocessWatch.elapsedMilliseconds}ms, '
      'overlay=${overlayWatch.elapsedMilliseconds}ms, '
      'backend=${backend.name.toUpperCase()}, '
      'mask=${(mask.maskAreaRatio * 100).toStringAsFixed(3)}%',
    );

    return SegmentationResult(
      overlayPngBytes: overlayPngBytes,
      maskPngBytes: maskPngBytes,
    );
  }

  Future<void> dispose() async {
    await _isolateInterpreter?.close();
    _isolateInterpreter = null;
    _interpreter?.close();
    _interpreter = null;
    _delegate?.delete();
    _delegate = null;
    _loadedBackend = null;
    _loadedThreadCount = null;
  }

  Future<void> _ensureInterpreter(_Backend backend, int threadCount) async {
    if (_interpreter != null &&
        _loadedBackend == backend &&
        _loadedThreadCount == threadCount) {
      return;
    }

    await dispose();

    await _loadInterpreter(backend, threadCount);
  }

  Future<void> _loadInterpreter(_Backend backend, int threadCount) async {
    final options = InterpreterOptions()..threads = threadCount;

    if (backend == _Backend.gpu && Platform.isAndroid) {
      _delegate = GpuDelegateV2();
      options.addDelegate(_delegate!);
    }

    final interpreter = await Interpreter.fromAsset(
      ModelConstants.assetPath,
      options: options,
    );
    _interpreter = interpreter;
    if (backend != _Backend.gpu || !Platform.isAndroid) {
      _isolateInterpreter = await IsolateInterpreter.create(
        address: interpreter.address,
        debugName: 'DentalAITfLite',
      );
    }
    _loadedBackend = backend;
    _loadedThreadCount = threadCount;
  }

  Future<void> _runInference(Object input, Object output) async {
    //forward pass

    final isolateInterpreter = _isolateInterpreter;
    if (isolateInterpreter != null) {
      await isolateInterpreter.run(input, output);
      return;
    }
    _interpreter!.run(input, output); // output is suspicious probality mask
  }
}
