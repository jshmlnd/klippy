import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooth_app/core/prefs/app_prefs.dart';
import 'package:photobooth_app/core/strip/strip_composer.dart';
import 'package:photobooth_app/core/strip/strip_preset.dart';
import 'package:photobooth_app/features/capture/camera_screen.dart';
import 'package:photobooth_app/features/result/result_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_camera_service.dart';
import '../../support/fake_composer.dart';

void main() {
  late AppPrefs prefs;
  late FakeComposer composer;
  late FakeCameraService camera;
  StripDraft? received;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    prefs = AppPrefs();
    composer = FakeComposer();
    received = null;
  });

  Future<void> pumpCameraScreen(
    WidgetTester tester, {
    FakeCameraService? cameraService,
    bool handOffStrip = true,
  }) async {
    camera = cameraService ?? FakeCameraService();
    await tester.pumpWidget(
      MaterialApp(
        home: CameraScreen(
          camera: camera,
          composer: composer,
          prefs: prefs,
          onStripReady: handOffStrip ? (draft) => received = draft : null,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows the four delay choices and counts down from 10',
      (tester) async {
    await pumpCameraScreen(tester);

    expect(find.text('5s'), findsOneWidget);
    expect(find.text('10s'), findsOneWidget);
    expect(find.text('15s'), findsOneWidget);
    expect(find.text('20s'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shutter')));
    await tester.pump();
    expect(find.text('10'), findsOneWidget);
    expect(tester.widget<Text>(find.text('10')).style!.fontSize,
        greaterThanOrEqualTo(100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('9'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tapping 5s selects it and remembers it', (tester) async {
    await pumpCameraScreen(tester);

    await tester.tap(find.byKey(const Key('delay-5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('shutter')));
    await tester.pump();

    expect(find.text('5'), findsOneWidget);
    expect(await prefs.getDelaySeconds(), 5);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('cancel stops the countdown and takes no picture',
      (tester) async {
    await pumpCameraScreen(tester);
    await tester.tap(find.byKey(const Key('shutter')));
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byKey(const Key('cancel')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 30));

    expect(camera.takeCount, 0);
    expect(find.byKey(const Key('shutter')), findsOneWidget);
  });

  testWidgets('choosing the 3-photo layout takes three shots', (tester) async {
    await pumpCameraScreen(tester);
    await tester.tap(find.byKey(const Key('delay-5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('layout-twoBySixThree')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('shutter')));

    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();

    expect(camera.takeCount, 3);
    expect(composer.composeCount, 1);
    expect(composer.lastShotCount, 3);
    expect(composer.lastPreset, StripPreset.twoBySixThree);
    expect(await prefs.getPreset(), StripPreset.twoBySixThree);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hands the composed strip over after four shots', (tester) async {
    await pumpCameraScreen(tester);
    await tester.tap(find.byKey(const Key('delay-5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('shutter')));

    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(camera.takeCount, 4);
    expect(composer.composeCount, 1);
    expect(composer.lastMirror, isFalse);
    expect(received, isNotNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the front camera preview is mirrored horizontally only',
      (tester) async {
    final camera = FakeCameraService()..isFront = true;
    await pumpCameraScreen(tester, cameraService: camera);

    final transform = tester.widget<Transform>(
      find.descendant(
        of: find.byType(AspectRatio),
        matching: find.byType(Transform),
      ),
    );
    expect(transform.transform.entry(0, 0), -1);
    expect(transform.transform.entry(1, 1), 1);
  });

  testWidgets('a failed camera flip shows the camera panel instead of crashing',
      (tester) async {
    final camera = FakeCameraService()..failOnFlip = StateError('flip failed');
    await pumpCameraScreen(tester, cameraService: camera);

    await tester.tap(find.byKey(const Key('flip')));
    await tester.pump();

    expect(find.textContaining('Camera access is off'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed compose clears the overlay and returns to the shutter',
      (tester) async {
    composer.failOnCompose = StateError('compose failed');
    await pumpCameraScreen(tester);
    await tester.tap(find.byKey(const Key('delay-5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('shutter')));

    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();

    expect(composer.composeCount, 1);
    expect(find.text('Developing…'), findsNothing);
    expect(find.byKey(const Key('shutter')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('retake from the result screen reuses this camera session',
      (tester) async {
    await pumpCameraScreen(tester, handOffStrip: false);
    await tester.tap(find.byKey(const Key('delay-5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('shutter')));

    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(ResultScreen), findsOneWidget);
    expect(camera.disposeCount, 1);

    await tester.tap(find.byKey(const Key('retake')));
    await tester.pumpAndSettle();

    expect(find.byType(ResultScreen), findsNothing);
    expect(find.byType(CameraScreen), findsOneWidget);
    expect(camera.initializeCount, 2);
    expect(find.byKey(const Key('shutter')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the capture guide takes the shape of the chosen layout', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpCameraScreen(tester);

    final guide = tester.getSize(find.byKey(const Key('capture-guide')));

    expect(guide.width / guide.height, closeTo(1080 / 720, 0.01));

    await tester.ensureVisible(find.byKey(const Key('layout-fourBySixLandscape')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('layout-fourBySixLandscape')));
    await tester.pump();
    final wide = tester.getSize(find.byKey(const Key('capture-guide')));

    expect(wide.width / wide.height, closeTo(3360 / 1920, 0.01));
  });

  testWidgets('landscape still shows the shutter, the delay choices and the countdown',
      (tester) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpCameraScreen(tester);

    expect(find.byKey(const Key('shutter')), findsOneWidget);
    expect(find.byKey(const Key('delay-5')), findsOneWidget);
    expect(find.byKey(const Key('delay-20')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shutter')));
    await tester.pump();
    expect(find.text('10'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a refused camera permission shows a message instead of a crash',
      (tester) async {
    final camera = FakeCameraService()
      ..failOnInitialize = CameraException('CameraAccessDenied', 'denied');
    await pumpCameraScreen(tester, cameraService: camera);

    expect(find.textContaining('Camera access is off'), findsOneWidget);
    expect(find.byKey(const Key('retry-camera')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('backgrounding the app cancels the countdown and reopens the camera',
      (tester) async {
    await pumpCameraScreen(tester);
    await tester.tap(find.byKey(const Key('shutter')));
    await tester.pump(const Duration(seconds: 2));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    await tester.pump(const Duration(seconds: 30));
    expect(camera.takeCount, 0);
    expect(find.byKey(const Key('shutter')), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(camera.initializeCount, 2);
  });
}
