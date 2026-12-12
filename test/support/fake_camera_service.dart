import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;
import 'package:photobooth_app/core/camera/camera_service.dart';

import 'fake_shots.dart';

/// A camera with no plugin behind it.
class FakeCameraService implements CameraService {
  int initializeCount = 0;
  int takeCount = 0;
  int disposeCount = 0;

  @override
  bool isFront = false;

  @override
  bool isInitialized = false;

  Object? failOnTake;
  Object? failOnInitialize;
  Object? failOnFlip;
  Completer<Uint8List>? pendingPicture;

  @override
  double get previewAspect => 16 / 9;

  @override
  Widget buildPreview() => const SizedBox(width: 1080, height: 1920);

  @override
  Future<void> initialize() async {
    initializeCount++;
    final failure = failOnInitialize;
    if (failure != null) throw failure;
    isInitialized = true;
  }

  @override
  Future<Uint8List> takePicture() {
    takeCount++;
    final failure = failOnTake;
    if (failure != null) throw failure;
    final pending = pendingPicture;
    if (pending != null) return pending.future;
    return Future.value(solidJpg(16, 12, img.ColorRgb8(10, 20, 30)));
  }

  @override
  Future<void> flip() async {
    final failure = failOnFlip;
    if (failure != null) throw failure;
    isFront = !isFront;
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
  }
}
