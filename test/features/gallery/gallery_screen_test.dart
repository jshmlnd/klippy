import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:photobooth_app/features/gallery/gallery_screen.dart';

import '../../support/fake_shots.dart';
import '../../support/fake_strip_store.dart';

void main() {
  late FakeStripStore store;

  setUp(() => store = FakeStripStore());

  Future<void> pumpGallery(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: GalleryScreen(store: store)));
    await tester.pumpAndSettle();
  }

  testWidgets('an empty album invites a strip', (tester) async {
    await pumpGallery(tester);

    expect(find.textContaining('No strips yet'), findsOneWidget);
  });

  testWidgets('a saved strip shows its date and place', (tester) async {
    await store.add(solidJpg(16, 48, img.ColorRgb8(200, 100, 50)),
        date: DateTime(2026, 3, 14), place: 'La Playa');

    await pumpGallery(tester);

    expect(find.text('14.03.2026'), findsOneWidget);
    expect(find.text('La Playa'), findsOneWidget);
  });

  testWidgets('a strip can be opened and deleted', (tester) async {
    final added = await store.add(solidJpg(16, 48, img.ColorRgb8(200, 100, 50)),
        date: DateTime(2026, 3, 14), place: 'La Playa');
    await pumpGallery(tester);

    await tester.tap(find.byKey(Key('strip-${added.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-strip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();

    expect(await store.load(), isEmpty);
    expect(find.textContaining('No strips yet'), findsOneWidget);
  });
}
