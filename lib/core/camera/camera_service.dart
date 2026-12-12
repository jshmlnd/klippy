import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// The camera surface and shutter the capture flow drives.
abstract class CameraService {
  bool get isInitialized;
  bool get isFront;

  /// Sensor width / height, e.g. 16 / 9.
  double get previewAspect;

  Widget buildPreview();
  Future<void> initialize();

  /// JPEG bytes of one shot.
  Future<Uint8List> takePicture();
  Future<void> flip();
  Future<void> dispose();
}
