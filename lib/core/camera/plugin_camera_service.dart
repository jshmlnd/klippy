import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

import 'camera_service.dart';

/// The real camera behind the `camera` plugin.
class PluginCameraService implements CameraService {
  CameraController? _controller;
  bool _isFront = false;

  @override
  bool get isInitialized => _controller?.value.isInitialized ?? false;

  @override
  bool get isFront => _isFront;

  @override
  // The plugin has no preview size until it is initialized.
  double get previewAspect =>
      isInitialized ? _controller!.value.aspectRatio : 4 / 3;

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return CameraPreview(controller);
  }

  @override
  Future<void> initialize() async {
    if (isInitialized) return;
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw CameraException('NoCamera', 'No camera is available.');
    }
    final wanted =
        _isFront ? CameraLensDirection.front : CameraLensDirection.back;
    final description = cameras.firstWhere(
      (camera) => camera.lensDirection == wanted,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      description,
      ResolutionPreset.veryHigh,
      enableAudio: false,
    );
    _controller = controller;
    try {
      await controller.initialize();
    } catch (_) {
      _controller = null;
      await controller.dispose();
      rethrow;
    }
  }

  @override
  Future<Uint8List> takePicture() async {
    final controller = _controller;
    if (controller == null) {
      throw CameraException('NotInitialized', 'The camera is not ready.');
    }
    return (await controller.takePicture()).readAsBytes();
  }

  @override
  Future<void> flip() async {
    _isFront = !_isFront;
    await dispose();
    await initialize();
  }

  @override
  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
