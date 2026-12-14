import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'camera_service.dart';

CameraService deviceCamera() => WebCameraService();

/// The browser's camera, opened with a single `getUserMedia` call.
///
/// The `camera` plugin opens one stream to ask permission, one per camera to
/// list them and one more to show it, and browsers may prompt for each.
class WebCameraService implements CameraService {
  web.MediaStream? _stream;
  web.HTMLVideoElement? _video;
  bool _wantsFront = false;
  bool _isFront = false;

  /// Bumped by [dispose], so a stream that arrives late is closed at once.
  int _generation = 0;

  @override
  bool get isInitialized => _video != null;

  /// Whether the preview and shots should be mirrored, as a selfie is. Only a
  /// camera that says it faces away is not; laptop webcams say nothing.
  @override
  bool get isFront => _isFront;

  @override
  double get previewAspect {
    final video = _video;
    if (video == null || video.videoHeight == 0) return 4 / 3;
    return video.videoWidth / video.videoHeight;
  }

  @override
  Widget buildPreview() {
    final video = _video;
    if (video == null) return const SizedBox.shrink();
    return HtmlElementView.fromTagName(
      key: ObjectKey(video),
      tagName: 'div',
      onElementCreated: (element) {
        (element as web.HTMLElement).append(video);
        // Moving a video in the page pauses it.
        video.play().toDart.ignore();
      },
    );
  }

  @override
  Future<void> initialize() async {
    if (isInitialized) return;
    final generation = _generation;
    final stream = await web.window.navigator.mediaDevices
        .getUserMedia(web.MediaStreamConstraints(
          video: {
            'facingMode': {'ideal': _wantsFront ? 'user' : 'environment'},
            'width': {'ideal': 1920},
            'height': {'ideal': 1080},
          }.jsify()!,
          audio: false.toJS,
        ))
        .toDart;
    final video = web.HTMLVideoElement()
      ..muted = true
      ..autoplay = true
      ..playsInline = true
      ..srcObject = stream;
    video.style
      ..width = '100%'
      ..height = '100%'
      ..objectFit = 'cover'
      ..pointerEvents = 'none';
    try {
      final ready = video.onLoadedMetadata.first;
      await video.play().toDart;
      if (video.videoWidth == 0) await ready;
    } catch (_) {
      _stop(stream);
      rethrow;
    }
    if (generation != _generation) return _stop(stream);
    final tracks = stream.getVideoTracks().toDart;
    _isFront = tracks.isEmpty ||
        tracks.first.getSettings().facingMode != 'environment';
    _stream = stream;
    _video = video;
  }

  @override
  Future<Uint8List> takePicture() async {
    final video = _video;
    if (video == null) throw StateError('The camera is not ready.');
    final canvas = web.HTMLCanvasElement()
      ..width = video.videoWidth
      ..height = video.videoHeight;
    canvas.context2D.drawImage(video, 0, 0);
    final url = canvas.toDataURL('image/jpeg', 0.92.toJS);
    return base64Decode(url.substring(url.indexOf(',') + 1));
  }

  @override
  Future<void> flip() async {
    _wantsFront = !_wantsFront;
    await dispose();
    await initialize();
  }

  @override
  Future<void> dispose() async {
    _generation++;
    final stream = _stream;
    _stream = null;
    _video = null;
    if (stream != null) _stop(stream);
  }

  void _stop(web.MediaStream stream) {
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
  }
}
