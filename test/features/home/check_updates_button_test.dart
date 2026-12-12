import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooth_app/core/updates/update_check.dart';
import 'package:photobooth_app/features/home/check_updates_button.dart';

void main() {
  Future<void> pumpButton(
    WidgetTester tester,
    Future<ReleaseInfo?> Function() latestRelease, {
    Future<void> Function(ReleaseInfo)? install,
  }) {
    return tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(actions: [
          CheckUpdatesButton(
            latestRelease: latestRelease,
            install: install ?? (_) async {},
            currentVersion: '0.1.0',
          ),
        ]),
      ),
    ));
  }

  const newer = ReleaseInfo(tag: 'v0.1.1', apkUrl: 'https://x/klippy.apk');

  testWidgets('a newer release is announced and can be installed',
      (tester) async {
    ReleaseInfo? installed;
    await pumpButton(tester, () async => newer, install: (release) async {
      installed = release;
    });

    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();

    expect(find.textContaining('v0.1.1 is available'), findsOneWidget);

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(installed, newer);
  });

  testWidgets('Later installs nothing', (tester) async {
    var installs = 0;
    await pumpButton(tester, () async => newer, install: (_) async {
      installs++;
    });

    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();

    expect(installs, 0);
  });

  testWidgets('the same version says up to date', (tester) async {
    await pumpButton(
        tester, () async => const ReleaseInfo(tag: 'v0.1.0', apkUrl: 'https://x'));

    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();

    expect(find.textContaining("You're up to date"), findsOneWidget);
  });

  testWidgets('a failed check shows a message instead of crashing',
      (tester) async {
    await pumpButton(tester, () async => throw const SocketExceptionStub());

    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();

    expect(find.textContaining("Couldn't check for updates"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed install shows a message instead of crashing',
      (tester) async {
    await pumpButton(tester, () async => newer,
        install: (_) async => throw Exception('no installer'));

    await tester.tap(find.byKey(const Key('check-updates')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.textContaining("Couldn't install the update"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class SocketExceptionStub implements Exception {
  const SocketExceptionStub();
}
