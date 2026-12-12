import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/camera/camera_service.dart';

enum CapturePhase { idle, counting, shooting, done, failed }

/// Drives the self-timer countdown and the four-shot sequence.
class CaptureController extends ChangeNotifier {
  CaptureController({
    required CameraService camera,
    required int delaySeconds,
    int shotCount = 4,
    Duration gap = const Duration(seconds: 3),
  }) : this._(camera, delaySeconds, shotCount, gap);

  CaptureController._(
      this._camera, this._delaySeconds, this._shotCount, this._gap);

  static const delayChoices = [5, 10, 15, 20];

  final CameraService _camera;
  final int _shotCount;
  final Duration _gap;
  final List<Uint8List> _shots = [];

  int _delaySeconds;
  Timer? _timer;
  CapturePhase _phase = CapturePhase.idle;
  int _secondsLeft = 0;
  bool _isInitialDelay = true;
  int _run = 0;
  String? _errorMessage;

  int get delaySeconds => _delaySeconds;
  bool get isInitialDelay => _isInitialDelay;
  int get secondsLeft => _secondsLeft;
  int get shotsTaken => _shots.length;
  List<Uint8List> get shots => List.unmodifiable(_shots);
  CapturePhase get phase => _phase;
  String? get errorMessage => _errorMessage;
  bool get canStart => _phase == CapturePhase.idle;

  void setDelay(int seconds) {
    if (_phase != CapturePhase.idle || !delayChoices.contains(seconds)) return;
    _delaySeconds = seconds;
    notifyListeners();
  }

  Future<void> start() async {
    if (_phase != CapturePhase.idle) return;
    _shots.clear();
    _errorMessage = null;
    _phase = CapturePhase.counting;
    _isInitialDelay = true;
    _secondsLeft = _delaySeconds;
    notifyListeners();
    _startCountdown();
  }

  void cancel() {
    if (_phase != CapturePhase.counting && _phase != CapturePhase.shooting) {
      return;
    }
    _run++;
    _timer?.cancel();
    _timer = null;
    _shots.clear();
    _phase = CapturePhase.idle;
    _secondsLeft = 0;
    _isInitialDelay = true;
    notifyListeners();
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _secondsLeft--;
      if (_secondsLeft > 0) {
        notifyListeners();
        return;
      }
      _timer?.cancel();
      _timer = null;
      _shoot();
    });
  }

  Future<void> _shoot() async {
    final run = _run;
    _phase = CapturePhase.shooting;
    _isInitialDelay = false;
    notifyListeners();
    try {
      final shot = await _camera.takePicture();
      if (run != _run) return;
      _shots.add(shot);
      if (_shots.length >= _shotCount) {
        _phase = CapturePhase.done;
      } else {
        _phase = CapturePhase.counting;
        _secondsLeft = _gap.inSeconds;
        notifyListeners();
        _startCountdown();
        return;
      }
    } catch (_) {
      if (run != _run) return;
      _phase = CapturePhase.failed;
      _errorMessage = 'Could not take the photo. Try again.';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    // Abandon any pending shot so its continuation cannot touch a disposed
    // notifier or start another countdown.
    _run++;
    _timer?.cancel();
    super.dispose();
  }
}
