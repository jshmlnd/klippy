import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooth_app/features/home/check_updates_button.dart';

void main() {
  Future<void> pumpButton(WidgetTester tester, Future<String?> Function() latestTag) {
    return tester.pumpWidget(MaterialApp(
      home: Scaffold(appBar: AppBar(actions: [CheckUpdatesButton(latestTag: latestTag, currentVersion: '0.1.0')])),
    ));
  }

  testWidgets('a newer release is announced with its tag', (tester) async {
    await pumpButton(tester, () async => 'v0.1.1');

    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();

    expect(find.textContaining('v0.1.1 is available'), findsOneWidget);
  });

  testWidgets('the same version says up to date', (tester) async {
    await pumpButton(tester, () async => 'v0.1.0');

    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();

    expect(find.textContaining("You're up to date"), findsOneWidget);
  });

  testWidgets('a failed check shows a message instead of crashing', (tester) async {
    await pumpButton(tester, () async => throw const SocketExceptionStub());

    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();

    expect(find.textContaining("Couldn't check for updates"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class SocketExceptionStub implements Exception {
  const SocketExceptionStub();
}
