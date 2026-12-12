import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/main.dart';

void main() {
  testWidgets('the app opens on the home screen', (tester) async {
    await tester.pumpWidget(const PhotoboothApp());
    await tester.pumpAndSettle();

    expect(find.text('Photobooth'), findsOneWidget);
    expect(find.text('Take a strip'), findsOneWidget);
  });
}
