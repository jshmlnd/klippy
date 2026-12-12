import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooth_app/core/prefs/app_prefs.dart';
import 'package:photobooth_app/core/strip/strip_composer.dart';
import 'package:photobooth_app/core/strip/strip_frame.dart';
import 'package:photobooth_app/features/result/result_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_composer.dart';
import '../../support/fake_gallery_saver.dart';
import '../../support/fake_strip_store.dart';
import '../../support/fake_shots.dart';

void main() {
  late AppPrefs prefs;
  late FakeComposer composer;
  late FakeGallerySaver saver;
  late FakeStripStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    prefs = AppPrefs();
    composer = FakeComposer();
    saver = FakeGallerySaver();
    store = FakeStripStore();
  });

  Future<void> pumpResultScreen(
    WidgetTester tester, {
    Widget Function()? retakeBuilder,
  }) async {
    final draft = StripDraft(
      masterJpg: photoLikeJpg(120, 160, 1),
      thumbJpg: photoLikeJpg(30, 40, 2),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ResultScreen(
          draft: draft,
          composer: composer,
          saver: saver,
          prefs: prefs,
          store: store,
          now: () => DateTime(2026, 3, 14),
          retakeBuilder: retakeBuilder,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('picking a frame redraws the strip and remembers it',
      (tester) async {
    await pumpResultScreen(tester);

    expect(composer.renderedFrames.last, StripFrame.white);
    await tester.tap(find.byKey(const Key('frame-kraft')));
    await tester.pumpAndSettle();

    expect(composer.renderedFrames.last, StripFrame.kraft);
    expect(await prefs.getFrame(), StripFrame.kraft);
  });

  testWidgets('typing a place redraws the caption', (tester) async {
    await pumpResultScreen(tester);

    await tester.enterText(find.byKey(const Key('place')), 'La Playa');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(composer.renderedCaptions.last, '14.03.26 · LA PLAYA');
  });

  testWidgets('Save to photos writes the strip to the gallery',
      (tester) async {
    await pumpResultScreen(tester);
    await tester.enterText(find.byKey(const Key('place')), 'La Playa');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    expect(saver.fileNames, ['Klippy_2026-03-14_La_Playa.jpg']);
    expect(find.text('Saved to your photos'), findsOneWidget);
    final kept = await store.load();
    expect(kept.single.place, 'La Playa');
    expect(kept.single.date, DateTime(2026, 3, 14));
  });

  testWidgets('a failed save shows the reason and keeps the strip',
      (tester) async {
    saver.failWith = 'Storage is full';
    await pumpResultScreen(tester);

    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Storage is full'), findsOneWidget);
    expect(find.byType(RawImage), findsOneWidget);
  });

  testWidgets('Retake goes back to the camera', (tester) async {
    await pumpResultScreen(tester,
        retakeBuilder: () => const Scaffold(body: Text('camera again')));

    await tester.tap(find.byKey(const Key('retake')));
    await tester.pumpAndSettle();

    expect(find.text('camera again'), findsOneWidget);
    expect(find.byType(ResultScreen), findsNothing);
  });

  testWidgets('Retake without a builder pops back to the screen below',
      (tester) async {
    final draft = StripDraft(
      masterJpg: photoLikeJpg(120, 160, 1),
      thumbJpg: photoLikeJpg(30, 40, 2),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ResultScreen(
                    draft: draft,
                    composer: composer,
                    saver: saver,
                    prefs: prefs,
                  ),
                ),
              ),
              child: const Text('camera'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('camera'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('retake')));
    await tester.pumpAndSettle();

    expect(find.byType(ResultScreen), findsNothing);
    expect(find.text('camera'), findsOneWidget);
  });
}
