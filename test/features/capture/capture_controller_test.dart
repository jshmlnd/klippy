import 'dart:async';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/features/capture/capture_controller.dart';

import '../../support/fake_camera_service.dart';

void main() {
  test('takes four shots at 5, 8, 11 and 14 seconds', () {
    fakeAsync((async) {
      final camera = FakeCameraService();
      final controller = CaptureController(camera: camera, delaySeconds: 5);
      controller.start();

      async.elapse(const Duration(seconds: 4));
      expect(camera.takeCount, 0);
      expect(controller.secondsLeft, 1);
      async.elapse(const Duration(seconds: 1));
      expect(camera.takeCount, 1);
      expect(controller.shotsTaken, 1);
      expect(controller.secondsLeft, 3);
      async.elapse(const Duration(seconds: 3));
      expect(camera.takeCount, 2);
      async.elapse(const Duration(seconds: 3));
      expect(camera.takeCount, 3);
      async.elapse(const Duration(seconds: 3));
      expect(camera.takeCount, 4);
      expect(controller.phase, CapturePhase.done);
      expect(controller.shots, hasLength(4));

      async.elapse(const Duration(seconds: 30));
      expect(camera.takeCount, 4);
    });
  });

  test('the gap is three seconds whatever the delay', () {
    fakeAsync((async) {
      final camera = FakeCameraService();
      final controller = CaptureController(camera: camera, delaySeconds: 10);
      controller.start();

      async.elapse(const Duration(seconds: 10));
      expect(camera.takeCount, 1);
      async.elapse(const Duration(seconds: 9));
      expect(camera.takeCount, 4);
      expect(controller.phase, CapturePhase.done);
    });
  });

  test('cancel during the delay takes no picture', () {
    fakeAsync((async) {
      final camera = FakeCameraService();
      final controller = CaptureController(camera: camera, delaySeconds: 5);
      controller.start();
      async.elapse(const Duration(seconds: 3));

      controller.cancel();

      expect(controller.phase, CapturePhase.idle);
      expect(controller.shots, isEmpty);
      async.elapse(const Duration(seconds: 30));
      expect(camera.takeCount, 0);
    });
  });

  test('cancel after the first shot discards the shots', () {
    fakeAsync((async) {
      final camera = FakeCameraService();
      final controller = CaptureController(camera: camera, delaySeconds: 5);
      controller.start();
      async.elapse(const Duration(seconds: 5));
      expect(controller.shots, hasLength(1));

      controller.cancel();

      expect(controller.phase, CapturePhase.idle);
      expect(controller.shots, isEmpty);
      async.elapse(const Duration(seconds: 30));
      expect(camera.takeCount, 1);
    });
  });

  test('cancel while a picture is being taken discards it', () {
    fakeAsync((async) {
      final camera = FakeCameraService();
      final pending = Completer<Uint8List>();
      camera.pendingPicture = pending;
      final controller = CaptureController(camera: camera, delaySeconds: 5);
      controller.start();
      async.elapse(const Duration(seconds: 5));
      expect(controller.phase, CapturePhase.shooting);

      controller.cancel();
      pending.complete(Uint8List.fromList([1]));
      async.flushMicrotasks();

      expect(controller.phase, CapturePhase.idle);
      expect(controller.shots, isEmpty);
    });
  });

  test('dispose while a picture is pending drops it and stops the sequence',
      () {
    fakeAsync((async) {
      final camera = FakeCameraService();
      final pending = Completer<Uint8List>();
      camera.pendingPicture = pending;
      final controller = CaptureController(camera: camera, delaySeconds: 5);
      controller.start();
      async.elapse(const Duration(seconds: 5));
      expect(controller.phase, CapturePhase.shooting);

      controller.dispose();
      pending.complete(Uint8List.fromList([1]));
      async.flushMicrotasks();

      expect(controller.shots, isEmpty);
      async.elapse(const Duration(seconds: 30));
      expect(camera.takeCount, 1);
    });
  });

  test('start is ignored while a sequence is running', () {
    fakeAsync((async) {
      final camera = FakeCameraService();
      final controller = CaptureController(camera: camera, delaySeconds: 5);
      controller.start();
      controller.start();
      controller.start();

      async.elapse(const Duration(seconds: 14));

      expect(camera.takeCount, 4);
    });
  });

  test('a failed picture ends the sequence with a message', () {
    fakeAsync((async) {
      final camera = FakeCameraService()..failOnTake = StateError('camera busy');
      final controller = CaptureController(camera: camera, delaySeconds: 5);
      controller.start();

      async.elapse(const Duration(seconds: 5));

      expect(controller.phase, CapturePhase.failed);
      expect(controller.errorMessage, isNotNull);
      async.elapse(const Duration(seconds: 30));
      expect(camera.takeCount, 1);
    });
  });

  test('the delay can only be changed while idle', () {
    fakeAsync((async) {
      final controller = CaptureController(camera: FakeCameraService(), delaySeconds: 10);
      controller.setDelay(5);
      expect(controller.delaySeconds, 5);
      controller.setDelay(7);
      expect(controller.delaySeconds, 5);
      controller.start();
      controller.setDelay(20);
      expect(controller.delaySeconds, 5);
    });
  });
}
