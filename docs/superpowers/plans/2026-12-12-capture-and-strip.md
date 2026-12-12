# Capture and Strip Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An Android app that takes a four-shot photobooth strip with a self-timer and saves it to the phone's gallery, with no account and no internet.

**Architecture:** A Flutter app with three screens: home, camera, result. The countdown and the four shots are a `ChangeNotifier` state machine behind a small `CameraService` interface, so tests drive it with a fake camera. The strip is drawn with Flutter's own canvas; the `image` package is used only to encode JPEG. Nothing in `lib/` is Android-specific, so iOS and the web come from the same code later.

**Tech Stack:** Flutter 3.50.3 / Dart 3.14.3, `camera`, `image`, `saver_gallery`, `shared_preferences`, `wakelock_plus`; `fake_async` in tests.

**Spec:** `docs/superpowers/specs/2026-12-12-photobooth-design.md` (in the repo after Task 1; before that, `C:\Users\Administrator.JOSHUAA\.opencode\plan\2026-12-12-photobooth-design.md`). This plan builds the capture half of the spec: "Capture", "Result" (without the note field and Save to collection), and the strip parts of "Data and security" and "Technical shape". The shared collection is a second plan.

## Global Constraints

- Work in `E:\GitHub\photobooth-app` on Windows, with Flutter 3.50.3 and Dart 3.14.3.
- Package name `photobooth_app`; application id `com.example.photobooth_app` (a placeholder until publishing); app label `Photobooth`.
- Android: `minSdk = 29`, compile and target SDK 36 (the template default). JDK 25 is on PATH and is supported by the template's Gradle 9.5.
- Dependencies are exactly `camera`, `image`, `saver_gallery`, `shared_preferences`, `wakelock_plus`, plus `fake_async` for tests. Add them with `flutter pub add`; do not hand-edit versions. The APIs used here were checked against camera 0.12.2, image 4.13.1 and saver_gallery 5.1.0.
- No Android-only code in `lib/`.
- Capture values from the spec: delay choices 5, 10, 15, 20 seconds (default 10); 4 shots; 3 seconds between shots; rear camera by default; front-camera shots mirrored; screen stays awake.
- Strip values from the spec: classic vertical strip, 4:3 photos centre-cropped, 1200 px wide, JPEG, master under 1 MB. Frames: white (default) #FFFFFF with caption #6E6E73; black #111111 with #F5F5F7; kraft #C9A97E with #4A3420; pink #F6C9D4 with #7A2E45.
- Caption format: `DD.MM.YY · PLACE` with the place uppercased, or the date alone when there is no place.
- User-facing copy is plain English, hard-coded in the widget.
- `flutter analyze` reports no issues and `flutter test` passes before every commit.

## Review Focus

- **Phone propped in portrait or landscape:** the controls stay on screen, and a 4:3 guide on the viewfinder shows exactly what the strip will keep (a portrait photo cropped to 4:3 otherwise loses heads without warning). Pinned in Task 5 by "the capture guide is 4:3 in portrait" and "landscape still shows the shutter, the delay choices and the countdown".
- **Camera permission refused:** the screen says how to turn it on and offers Retry; it never crashes or stays blank. Pinned in Task 5 by "a refused camera permission shows a message instead of a crash".
- **App backgrounded mid-countdown (call, lock, home):** the sequence stops, nothing is shot, and the camera starts again when they return. Pinned in Task 5 by "backgrounding the app cancels the countdown and reopens the camera".
- **Gallery save fails (storage full, system refusal):** the reason is shown and the strip stays on screen so it can be saved again. Pinned in Task 6 by "a failed save shows the reason and keeps the strip".
- **Double tap on the shutter:** the sequence starts once; the second tap fires nothing extra. Pinned in Task 4 by "start is ignored while a sequence is running".

## File Map

| File | Responsibility |
|---|---|
| `lib/main.dart` | App entry: loads the caption font, runs `PhotoboothApp` on the home screen. |
| `lib/core/strip/strip_frame.dart` | The four frames: background and caption colours. |
| `lib/core/strip/strip_layout.dart` | Geometry: where the four photos and the caption sit on a strip of a given width; `centerCrop`. |
| `lib/core/strip/caption.dart` | The caption text, `DD.MM.YY · PLACE`. |
| `lib/core/strip/strip_composer.dart` | `StripDraft` and the `StripComposer` interface. |
| `lib/core/strip/canvas_strip_composer.dart` | Draws the master, the thumbnail and the framed strip; JPEG encoding; caption font loading. |
| `lib/core/camera/camera_service.dart` | The camera interface shared by the app and the tests. |
| `lib/core/camera/plugin_camera_service.dart` | The real camera, on top of the `camera` package. |
| `lib/core/gallery/gallery_saver.dart` | The gallery interface and `GallerySaveException`. |
| `lib/core/gallery/plugin_gallery_saver.dart` | Saves a strip to the phone's gallery with `saver_gallery`. |
| `lib/core/prefs/app_prefs.dart` | Remembers the last delay and frame. |
| `lib/features/home/home_screen.dart` | One button: take a strip. |
| `lib/features/capture/capture_controller.dart` | The delay, the countdown and the four shots, as a state machine. |
| `lib/features/capture/camera_screen.dart` | Viewfinder, delay choices, countdown, thumbnails, cancel. |
| `lib/features/result/result_screen.dart` | The finished strip: frame, date, place, save, retake. |
| `test/support/` | Fakes and fixtures: camera, composer, gallery saver, JPEG shots. |

---

### Task 1: Scaffold the app and build a debug APK

**Files:**
- Create: the Flutter project in the repo root (`flutter create`)
- Create: `docs/superpowers/specs/2026-12-12-photobooth-design.md` (copied from the plan folder)
- Create: `docs/superpowers/plans/2026-12-12-capture-and-strip.md` (copied from the plan folder)
- Create: `assets/fonts/CourierPrime-Regular.ttf`, `assets/fonts/OFL.txt`
- Modify: `pubspec.yaml`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, `.gitignore`
- Delete: `test/widget_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: the project every later task builds in.

- [ ] **Step 1: Make the folder a git repo**

```powershell
git init
```

- [ ] **Step 2: Create the Flutter project in place**

```powershell
flutter create --org com.example --project-name photobooth_app --platforms android .
```

- [ ] **Step 3: Copy the spec and this plan into the repo**

Copy `2026-12-12-photobooth-design.md` from `C:\Users\Administrator.JOSHUAA\.opencode\plan` to `docs\superpowers\specs\`, and this file to `docs\superpowers\plans\`. Append a line `.superpowers/` to `.gitignore`.

- [ ] **Step 4: Add the dependencies**

```powershell
flutter pub add camera image saver_gallery shared_preferences wakelock_plus
flutter pub add --dev fake_async
```

- [ ] **Step 5: Add the caption font**

```powershell
New-Item -ItemType Directory -Force assets\fonts | Out-Null
curl.exe -L -o assets\fonts\CourierPrime-Regular.ttf https://raw.githubusercontent.com/google/fonts/main/ofl/courierprime/CourierPrime-Regular.ttf
curl.exe -L -o assets\fonts\OFL.txt https://raw.githubusercontent.com/google/fonts/main/ofl/courierprime/OFL.txt
```

The TTF must be 71,188 bytes. If it is not, the URL has moved: stop and report it. Under `flutter:` in `pubspec.yaml`, keep `uses-material-design: true` and add:

```yaml
  assets:
    - assets/fonts/CourierPrime-Regular.ttf
    - assets/fonts/OFL.txt
```

- [ ] **Step 6: Set the Android minimum and the app label**

In `android/app/build.gradle.kts`, replace `minSdk = flutter.minSdkVersion` with `minSdk = 29`. In `android/app/src/main/AndroidManifest.xml`, set `android:label="Photobooth"`.

- [ ] **Step 7: Delete the template counter test**

Delete `test/widget_test.dart`.

- [ ] **Step 8: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter build apk --debug`
Expected: `Built build\app\outputs\flutter-apk\app-debug.apk`

If the build fails with a Java version error, run `flutter config --jdk-dir "C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot"` and build again. Name the JDK that worked in the commit message.

- [ ] **Step 9: Commit**

```powershell
git add -A
git commit -m "chore: scaffold Flutter app for Android"
```

### Task 2: Strip layout and caption text

**Files:**
- Create: `lib/core/strip/strip_frame.dart`
- Create: `lib/core/strip/strip_layout.dart`
- Create: `lib/core/strip/caption.dart`
- Test: `test/core/strip/strip_layout_test.dart`
- Test: `test/core/strip/caption_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `enum StripFrame { white, black, kraft, pink }` with `Color get background` and `Color get caption` from an extension `StripFrameColors`, using the hex values in Global Constraints.
  - `class StripLayout { final int width; final int height; final List<Rect> photoRects; final Rect captionRect; static StripLayout forWidth(int width, {required bool withCaption}); }`. Scaled from a 1200 px base: side margin 60, top margin 60, gap 40, caption area 200, each rounded after scaling by `width / 1200`. Photo width is `width - 2 * side`; photo height is `round(photo width * 3 / 4)`. `photoRects` holds four rects, top to bottom. With `withCaption: false`, the caption area becomes a bottom margin equal to the top margin and `captionRect` is `Rect.zero`.
  - `Rect centerCrop(Size source, {double aspect = 4 / 3})`: the largest centred rect of that aspect inside `source`.
  - `const int maxPlaceLength = 28;`
  - `String stripCaption({required DateTime date, required String place})`: `DD.MM.YY`, then ` · ` and the place uppercased with runs of whitespace collapsed, when the place is not blank. A place longer than 28 characters is cut to 27 and ends with `…`.

- [ ] **Step 1: Write the failing layout tests**

```dart
// test/core/strip/strip_layout_test.dart
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/core/strip/strip_layout.dart';

void main() {
  group('StripLayout', () {
    test('four 4:3 photos stacked on a 1200 px strip, with a caption area', () {
      final layout = StripLayout.forWidth(1200, withCaption: true);

      expect(layout.width, 1200);
      expect(layout.height, 3620);
      expect(layout.photoRects, hasLength(4));
      expect(layout.photoRects.first, const Rect.fromLTWH(60, 60, 1080, 810));
      expect(layout.photoRects[1].top, 910);
      expect(layout.photoRects.last.bottom, 3420);
      expect(layout.captionRect, const Rect.fromLTWH(60, 3420, 1080, 200));
    });

    test('the master has no caption area', () {
      final layout = StripLayout.forWidth(1200, withCaption: false);

      expect(layout.height, 3480);
      expect(layout.captionRect, Rect.zero);
      expect(layout.photoRects, hasLength(4));
    });

    test('scales down to thumbnail width', () {
      final layout = StripLayout.forWidth(300, withCaption: true);

      expect(layout.photoRects.first, const Rect.fromLTWH(15, 15, 270, 203));
      expect(layout.height, 907);
    });
  });

  group('centerCrop', () {
    test('crops the sides of a 16:9 photo', () {
      expect(centerCrop(const Size(1920, 1080)), const Rect.fromLTWH(240, 0, 1440, 1080));
    });

    test('crops the top and bottom of a portrait photo', () {
      expect(centerCrop(const Size(1080, 1440)), const Rect.fromLTWH(0, 315, 1080, 810));
    });

    test('keeps a 4:3 photo whole', () {
      expect(centerCrop(const Size(1440, 1080)), const Rect.fromLTWH(0, 0, 1440, 1080));
    });
  });
}
```

- [ ] **Step 2: Run the layout tests to verify they fail**

Run: `flutter test test/core/strip/strip_layout_test.dart`
Expected: FAIL, because `strip_layout.dart` does not exist.

- [ ] **Step 3: Write the failing caption tests**

```dart
// test/core/strip/caption_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/core/strip/caption.dart';

void main() {
  group('stripCaption', () {
    test('prints the date and the place', () {
      expect(stripCaption(date: DateTime(2026, 3, 14), place: 'La Playa'), '14.03.26 · LA PLAYA');
    });

    test('prints the date alone when there is no place', () {
      expect(stripCaption(date: DateTime(2026, 3, 14), place: '   '), '14.03.26');
    });

    test('pads single-digit days and months', () {
      expect(stripCaption(date: DateTime(2026, 1, 2), place: ''), '01.02.26');
    });

    test('collapses spaces and uppercases the place', () {
      expect(stripCaption(date: DateTime(2026, 3, 14), place: '  the   noodle  bar '), '14.03.26 · THE NOODLE BAR');
    });

    test('cuts a long place to 28 characters', () {
      final caption = stripCaption(date: DateTime(2026, 3, 14), place: 'A' * 40);

      expect(caption.split(' · ').last, hasLength(28));
      expect(caption, endsWith('…'));
    });

    test('keeps accents and symbols', () {
      expect(stripCaption(date: DateTime(2026, 3, 14), place: 'Café ☕'), '14.03.26 · CAFÉ ☕');
    });
  });
}
```

- [ ] **Step 4: Run the caption tests to verify they fail**

Run: `flutter test test/core/strip/caption_test.dart`
Expected: FAIL, because `caption.dart` does not exist.

- [ ] **Step 5: Implement the three files**

`strip_frame.dart`, `strip_layout.dart` and `caption.dart` with exactly the interfaces above. `StripLayout.forWidth` computes the scaled parts once and builds the four rects from them.

- [ ] **Step 6: Run the tests and the analyzer**

Run: `flutter test test/core/strip/`
Expected: all tests pass.
Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 7: Commit**

```powershell
git add lib/core/strip test/core/strip
git commit -m "feat: strip layout, frames and caption text"
```

### Task 3: Strip composer

**Files:**
- Create: `lib/core/strip/strip_composer.dart`
- Create: `lib/core/strip/canvas_strip_composer.dart`
- Create: `test/support/fake_shots.dart`
- Test: `test/core/strip/strip_composer_test.dart`

**Interfaces:**
- Consumes: `StripFrame`, `StripLayout.forWidth`, `centerCrop`.
- Produces:

```dart
class StripDraft {
  final Uint8List masterJpg;   // four shots, no frame, no caption
  final Uint8List thumbJpg;    // the master at thumbnail width
  const StripDraft({required this.masterJpg, required this.thumbJpg});
}

abstract class StripComposer {
  Future<StripDraft> compose({required List<Uint8List> shots, required bool mirror});
  Future<ui.Image> renderFramedImage({required Uint8List masterJpg, required StripFrame frame, required String caption});
  Future<Uint8List> renderFramedJpg({required Uint8List masterJpg, required StripFrame frame, required String caption});
}

class CanvasStripComposer implements StripComposer {
  const CanvasStripComposer();
}
```

Constants in `canvas_strip_composer.dart`: `stripWidth = 1200`, `thumbWidth = 300`, `masterJpgQuality = 82`, `thumbJpgQuality = 80`, `framedJpgQuality = 90`, `captionFontFamily = 'CourierPrime'`, and `Future<void> loadCaptionFont()` which loads `assets/fonts/CourierPrime-Regular.ttf` with a `FontLoader`.

- [ ] **Step 1: Write the test fixtures**

`test/support/fake_shots.dart` exports three functions that return JPEG bytes using the `image` package:
- `Uint8List solidJpg(int width, int height, img.ColorRgb8 color)`: one flat colour.
- `Uint8List splitJpg(int width, int height, img.ColorRgb8 left, img.ColorRgb8 right)`: left half one colour, right half the other.
- `Uint8List photoLikeJpg(int width, int height, int seed)`: a diagonal two-colour gradient with ±10 random noise per channel from a seeded generator, so the result compresses like a real photo.

- [ ] **Step 2: Write the failing composer tests**

Imports: `dart:ui` unaliased (for `Rect`, `Image`, `ImageByteFormat`) and `package:image/image.dart` as `img`. Start the file with `TestWidgetsFlutterBinding.ensureInitialized();` and `setUpAll(loadCaptionFont);`. Helpers: `pixelAt(img.Image image, Rect rect)` reads the pixel at the rect's centre; `expectClose(actual, expected)` compares channels with a tolerance of 12. `red`, `green`, `blue` and `yellow` are `img.ColorRgb8` constants: (220, 30, 30), (30, 200, 30), (30, 30, 220), (230, 220, 30).

```dart
test('the master holds the four shots in order', () async {
  final draft = await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

  final master = img.decodeJpg(draft.masterJpg)!;
  final layout = StripLayout.forWidth(1200, withCaption: false);
  expect(master.width, 1200);
  expect(master.height, 3480);
  expectClose(pixelAt(master, layout.photoRects[0]), red);
  expectClose(pixelAt(master, layout.photoRects[1]), green);
  expectClose(pixelAt(master, layout.photoRects[2]), blue);
  expectClose(pixelAt(master, layout.photoRects[3]), yellow);
});

test('the thumbnail is 300 px wide', () async {
  final draft = await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

  final thumb = img.decodeJpg(draft.thumbJpg)!;
  expect(thumb.width, 300);
  expect(thumb.height, 907);
});

test('mirroring flips each shot left to right', () async {
  final shot = splitJpg(1920, 1440, red, blue);
  final draft = await const CanvasStripComposer().compose(shots: [shot, shot, shot, shot], mirror: true);

  final master = img.decodeJpg(draft.masterJpg)!;
  final rect = StripLayout.forWidth(1200, withCaption: false).photoRects.first;
  expectClose(pixelAt(master, Rect.fromLTWH(rect.left + rect.width * 0.25, rect.top, 1, rect.height)), blue);
  expectClose(pixelAt(master, Rect.fromLTWH(rect.left + rect.width * 0.75, rect.top, 1, rect.height)), red);
});

test('a framed strip is the master plus a caption area in the frame colour', () async {
  final draft = await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

  final framed = await const CanvasStripComposer().renderFramedImage(
    masterJpg: draft.masterJpg, frame: StripFrame.black, caption: '14.03.26 · LA PLAYA');

  expect(framed.width, 1200);
  expect(framed.height, 3620);
  final bytes = (await framed.toByteData(format: ImageByteFormat.rawRgba))!.buffer.asUint8List();
  expect(bytes[0], 17); // pixel (2, 2) is in the black margin
  expect(bytes[1], 17);
  expect(bytes[2], 17);
  var ink = 0; // caption-coloured pixels inside the caption area
  for (var y = 3420; y < 3620; y++) {
    for (var x = 60; x < 1140; x++) {
      final i = (y * 1200 + x) * 4;
      if (bytes[i] > 200 && bytes[i + 1] > 200 && bytes[i + 2] > 200) ink++;
    }
  }
  expect(ink, greaterThan(500));
});

test('the framed JPEG decodes at strip size', () async {
  final draft = await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

  final jpg = await const CanvasStripComposer().renderFramedJpg(
    masterJpg: draft.masterJpg, frame: StripFrame.white, caption: '14.03.26');

  final decoded = img.decodeJpg(jpg)!;
  expect(decoded.width, 1200);
  expect(decoded.height, 3620);
});

test('a caption with an accent and an emoji renders', () async {
  final draft = await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

  await const CanvasStripComposer().renderFramedImage(
    masterJpg: draft.masterJpg, frame: StripFrame.kraft, caption: '14.03.26 · CAFÉ ☕');
});

test('the master stays under 1 MB with photo-like 1080p shots', () async {
  final shots = List.generate(4, (i) => photoLikeJpg(1920, 1080, i + 1));

  final draft = await const CanvasStripComposer().compose(shots: shots, mirror: false);

  expect(draft.masterJpg.lengthInBytes, lessThanOrEqualTo(1000000));
});
```

`fourShots()` returns four 1920×1440 solid JPEGs: red, green, blue, yellow.

- [ ] **Step 3: Run the composer tests to verify they fail**

Run: `flutter test test/core/strip/strip_composer_test.dart`
Expected: FAIL, because `strip_composer.dart` does not exist.

- [ ] **Step 4: Implement the composer**

`compose`: decode each shot with `ui.instantiateImageCodec`, crop it with `centerCrop` and draw it into `StripLayout.forWidth(stripWidth, withCaption: false)` on a `PictureRecorder` canvas; when `mirror` is true, flip each shot horizontally before drawing. Encode the recorded picture as the master, then draw the same picture down to `thumbWidth` and encode the thumbnail. Dispose each decoded image and codec after drawing.

`renderFramedImage`: decode the master, draw it at the top of a canvas of `StripLayout.forWidth(stripWidth, withCaption: true)` filled with `frame.background`, then draw `caption` centred in `captionRect` with a `TextPainter` in `captionFontFamily` at 44 px with letter spacing 3, colour `frame.caption`, and `fontFamilyFallback: ['Noto Color Emoji', 'sans-serif']`. Return `Picture.toImage`.

`renderFramedJpg`: the same drawing, then `toByteData(format: rawRgba)` → `img.Image.fromBytes(numChannels: 4)` → `img.encodeJpg(quality: framedJpgQuality)`.

All JPEG encoding runs inside `Isolate.run`, on a `TransferableTypedData` of the RGBA bytes, so the UI does not freeze.

If the 1 MB test fails, lower `masterJpgQuality` (never below 70) and then `stripWidth` to 1080 until it passes, and record the final values in the commit message.

- [ ] **Step 5: Run the tests and the analyzer**

Run: `flutter test test/core/strip/`
Expected: all tests pass.
Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 6: Commit**

```powershell
git add lib/core/strip test/core/strip test/support
git commit -m "feat: compose the master, thumbnail and framed strip"
```

### Task 4: Capture controller

**Files:**
- Create: `lib/core/camera/camera_service.dart`
- Create: `lib/features/capture/capture_controller.dart`
- Create: `test/support/fake_camera_service.dart`
- Test: `test/features/capture/capture_controller_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces:

```dart
abstract class CameraService {
  bool get isInitialized;
  bool get isFront;
  double get previewAspect;   // sensor width / height, e.g. 16 / 9
  Widget buildPreview();
  Future<void> initialize();
  Future<Uint8List> takePicture();   // JPEG bytes
  Future<void> flip();
  Future<void> dispose();
}

enum CapturePhase { idle, counting, shooting, done, failed }

class CaptureController extends ChangeNotifier {
  CaptureController({
    required CameraService camera,
    required int delaySeconds,
    int shotCount = 4,
    Duration gap = const Duration(seconds: 3),
  });

  static const delayChoices = [5, 10, 15, 20];

  int get delaySeconds;
  bool get isInitialDelay;   // true while counting down before the first shot
  int get secondsLeft;       // the number shown on screen
  int get shotsTaken;
  List<Uint8List> get shots; // unmodifiable
  CapturePhase get phase;
  String? get errorMessage;
  bool get canStart;         // phase == CapturePhase.idle

  void setDelay(int seconds);  // ignored unless idle and in delayChoices
  Future<void> start();        // ignored unless idle
  void cancel();               // counting or shooting -> idle, shots discarded
}
```

- [ ] **Step 1: Write the camera interface and the fake**

`camera_service.dart` holds the interface above. `test/support/fake_camera_service.dart` implements it with no plugin: `initializeCount`, `takeCount`, `isFront`, `isInitialized`, `buildPreview()` returning `SizedBox(width: 1080, height: 1920)` and `previewAspect` of `16 / 9`. `takePicture()` returns `solidJpg(16, 12, img.ColorRgb8(10, 20, 30))` by default, throws `failOnTake` when that is set, and returns `pendingPicture.future` when a `Completer` is set. `initialize()` throws `failOnInitialize` when that is set.

- [ ] **Step 2: Write the failing controller tests**

Each test runs inside `fakeAsync((async) { ... })` so seconds pass instantly.

```dart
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
```

- [ ] **Step 3: Run the controller tests to verify they fail**

Run: `flutter test test/features/capture/capture_controller_test.dart`
Expected: FAIL, because `capture_controller.dart` does not exist.

- [ ] **Step 4: Implement the controller**

`start()` clears the shots, sets `phase = counting`, `isInitialDelay = true`, `secondsLeft = delaySeconds` and starts a one-second `Timer.periodic`. Each tick decrements `secondsLeft`; at zero it stops the timer and calls `_shoot()`. `_shoot()` sets `phase = shooting`, awaits `camera.takePicture()` and appends the bytes. On failure it sets `phase = failed` with the message `Could not take the photo. Try again.` and stops. After a successful shot it either sets `phase = done` (all four taken) or starts a new countdown of `gap` seconds with `isInitialDelay = false`. `cancel()` stops the timer, marks the run as cancelled so a picture still in flight is dropped when it returns, clears the shots and returns to `idle`. Every state change calls `notifyListeners()`.

- [ ] **Step 5: Run the tests and the analyzer**

Run: `flutter test test/features/capture/`
Expected: all tests pass.
Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 6: Commit**

```powershell
git add lib/core/camera lib/features/capture test/features/capture test/support
git commit -m "feat: self-timer countdown and four-shot sequence"
```

### Task 5: Camera screen, preferences and the real camera

**Files:**
- Create: `lib/core/prefs/app_prefs.dart`
- Create: `lib/core/camera/plugin_camera_service.dart`
- Create: `lib/features/capture/camera_screen.dart`
- Create: `test/support/fake_composer.dart`
- Test: `test/core/prefs/app_prefs_test.dart`
- Test: `test/features/capture/camera_screen_test.dart`

**Interfaces:**
- Consumes: `CameraService`, `CaptureController`, `CapturePhase`, `StripComposer`, `StripDraft`.
- Produces:

```dart
class AppPrefs {
  Future<int> getDelaySeconds();            // 10 when unset or not in CaptureController.delayChoices
  Future<void> setDelaySeconds(int seconds);
  Future<StripFrame> getFrame();            // white when unset or unknown
  Future<void> setFrame(StripFrame frame);
}

class PluginCameraService implements CameraService { ... }   // see Step 4

class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    required this.camera,   // CameraService; tests pass a fake
    required this.composer, // StripComposer
    required this.prefs,    // AppPrefs
    this.onStripReady,      // void Function(StripDraft draft)?; when null the screen navigates instead
  });
}
```

Keys on the screen: `back`, `flip`, `shutter`, `cancel`, `delay-5`, `delay-10`, `delay-15`, `delay-20`, `capture-guide`, `flash`.

- [ ] **Step 1: Write the failing preferences tests**

Use `SharedPreferences.setMockInitialValues` before each test.

```dart
test('defaults to a 10 second delay and the white frame', () async {
  SharedPreferences.setMockInitialValues({});

  final prefs = AppPrefs();

  expect(await prefs.getDelaySeconds(), 10);
  expect(await prefs.getFrame(), StripFrame.white);
});

test('remembers the delay and the frame', () async {
  SharedPreferences.setMockInitialValues({});
  final prefs = AppPrefs();

  await prefs.setDelaySeconds(15);
  await prefs.setFrame(StripFrame.kraft);

  expect(await prefs.getDelaySeconds(), 15);
  expect(await prefs.getFrame(), StripFrame.kraft);
});

test('falls back to 10 seconds for an unknown stored delay', () async {
  SharedPreferences.setMockInitialValues({'delay_seconds': 7});

  expect(await AppPrefs().getDelaySeconds(), 10);
});
```

- [ ] **Step 2: Run the preferences tests to verify they fail**

Run: `flutter test test/core/prefs/app_prefs_test.dart`
Expected: FAIL, because `app_prefs.dart` does not exist.

- [ ] **Step 3: Implement `AppPrefs`**

Store under the keys `delay_seconds` (int) and `frame` (`frame.name`).

- [ ] **Step 4: Implement the plugin camera service**

`initialize()`: when not initialized, get the camera list once with `availableCameras()`, pick the back or front lens to match `isFront` (falling back to the first camera), create `CameraController(description, ResolutionPreset.veryHigh, enableAudio: false)` and await its `initialize()`. Errors from the plugin (such as `CameraException('CameraAccessDenied')`) propagate to the screen. `buildPreview()` returns `CameraPreview(controller)`. `previewAspect` is `controller.value.aspectRatio`. `takePicture()` reads the `XFile` bytes. `flip()` toggles `isFront`, disposes and initializes again. `dispose()` disposes the controller and clears it. This class has no unit test; the phone check in Task 8 exercises it.

- [ ] **Step 5: Write the fake composer**

`test/support/fake_composer.dart`: `FakeComposer implements StripComposer`. It counts `compose` calls in `composeCount` and remembers `lastMirror`; it records every `renderFramedImage` call's frame and caption in `renderedFrames` and `renderedCaptions`; `renderFramedImage` returns a 4×4 `ui.Image`; the other methods return empty byte lists.

- [ ] **Step 6: Write the failing camera screen tests**

`pumpCameraScreen(tester, {camera})` pumps `MaterialApp(home: CameraScreen(camera: camera ?? FakeCameraService(), composer: composer, prefs: prefs, onStripReady: (draft) => received = draft))`, and stores the camera it used in the test's `camera` variable. `setUp` calls `SharedPreferences.setMockInitialValues({})` because the screen uses the real `AppPrefs`. Use `tester.pump(Duration)` during countdowns; `pumpAndSettle` hangs while a countdown timer is running. Any test that leaves the one-second timer running ends with `await tester.pumpWidget(const SizedBox());`, which disposes the screen.

```dart
testWidgets('shows the four delay choices and counts down from 10', (tester) async {
  await pumpCameraScreen(tester);

  expect(find.text('5s'), findsOneWidget);
  expect(find.text('10s'), findsOneWidget);
  expect(find.text('15s'), findsOneWidget);
  expect(find.text('20s'), findsOneWidget);

  await tester.tap(find.byKey(const Key('shutter')));
  await tester.pump();
  expect(find.text('10'), findsOneWidget);
  expect(tester.widget<Text>(find.text('10')).style!.fontSize, greaterThanOrEqualTo(100));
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

testWidgets('cancel stops the countdown and takes no picture', (tester) async {
  await pumpCameraScreen(tester);
  await tester.tap(find.byKey(const Key('shutter')));
  await tester.pump(const Duration(seconds: 2));

  await tester.tap(find.byKey(const Key('cancel')));
  await tester.pump();
  await tester.pump(const Duration(seconds: 30));

  expect(camera.takeCount, 0);
  expect(find.byKey(const Key('shutter')), findsOneWidget);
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

testWidgets('the capture guide is 4:3 in portrait', (tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await pumpCameraScreen(tester);

  final guide = tester.getSize(find.byKey(const Key('capture-guide')));

  expect(guide.width / guide.height, closeTo(4 / 3, 0.01));
});

testWidgets('landscape still shows the shutter, the delay choices and the countdown', (tester) async {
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

testWidgets('a refused camera permission shows a message instead of a crash', (tester) async {
  final camera = FakeCameraService()..failOnInitialize = CameraException('CameraAccessDenied', 'denied');
  await pumpCameraScreen(tester, camera: camera);

  expect(find.textContaining('Camera access is off'), findsOneWidget);
  expect(find.byKey(const Key('retry-camera')), findsOneWidget);
  expect(tester.takeException(), isNull);
});

testWidgets('backgrounding the app cancels the countdown and reopens the camera', (tester) async {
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
```

- [ ] **Step 7: Run the camera screen tests to verify they fail**

Run: `flutter test test/features/capture/camera_screen_test.dart`
Expected: FAIL, because `camera_screen.dart` does not exist.

- [ ] **Step 8: Implement the camera screen**

State: the service, a `CaptureController`, `_cameraError`, `_developing`, `_handled`, `_flash`.

- `initState`: create the controller with a 10 second delay, load the saved delay and apply it, call `_init()`, enable the wakelock with `WakelockPlus.enable()` (unawaited, errors swallowed, so tests need no plugin).
- `_init()`: `await camera.initialize()`; on any exception set `_cameraError`.
- `didChangeAppLifecycleState`: on `inactive` or `paused`, `controller.cancel()`, `await camera.dispose()`, rebuild; on `resumed`, `_init()`.
- `dispose`: cancel, dispose the controller, dispose the camera, `WakelockPlus.disable()`.
- On `CapturePhase.done` (once): set `_developing`, `await composer.compose(shots: controller.shots, mirror: camera.isFront)`, then call `onStripReady` or push a placeholder route that shows `Strip ready`.
- On a new shot: show the `flash` overlay for 150 ms.
- Layout, as a `Stack`: the preview, centred in an `AspectRatio` whose ratio is `camera.previewAspect` in landscape and its inverse in portrait, wrapped in `Transform.scale(scale: camera.isFront ? -1 : 1)`; the 4:3 capture guide on top of it, dimming everything outside the guide, with the guide itself keyed `capture-guide`; the countdown digits in the centre at 40% of the screen's shortest side, with `Get ready` before the first shot and `Shot N of 4` between shots; a row of four thumbnails; the controls, with `back` and `flip` at the top, and at the bottom the four delay choices and the shutter while idle, or `Cancel` while counting. `back` pops the route; `flip` awaits `camera.flip()` and rebuilds; tapping a delay choice calls `controller.setDelay(seconds)` and `prefs.setDelaySeconds(seconds)`.
- The spec says the viewfinder fills the screen. Here it is fitted inside the screen instead, so the guide can show the true 4:3 crop. Black bars above and below are expected in portrait.
- When `_cameraError` is set: show `Camera access is off. Turn it on in Settings > Apps > Photobooth > Permissions, then try again.` with a `retry-camera` button that calls `_init()`.
- While `_developing`: show `Developing…` over the preview.

- [ ] **Step 9: Run the tests and the analyzer**

Run: `flutter test test/core/prefs/ test/features/capture/`
Expected: all tests pass.
Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 10: Commit**

```powershell
git add lib/core/camera lib/core/prefs lib/features/capture test/core/prefs test/features/capture test/support
git commit -m "feat: camera screen with delay, countdown and cancel"
```

### Task 6: Result screen and gallery saving

**Files:**
- Create: `lib/core/gallery/gallery_saver.dart`
- Create: `lib/core/gallery/plugin_gallery_saver.dart`
- Create: `lib/features/result/result_screen.dart`
- Create: `test/support/fake_gallery_saver.dart`
- Modify: `lib/features/capture/camera_screen.dart` (the placeholder route)
- Test: `test/features/result/result_screen_test.dart`

**Interfaces:**
- Consumes: `StripDraft`, `StripComposer`, `StripFrame`, `stripCaption`, `AppPrefs`.
- Produces:

```dart
class GallerySaveException implements Exception {
  final String message;
  const GallerySaveException(this.message);
}

abstract class GallerySaver {
  Future<void> saveStrip(Uint8List jpg, {required DateTime date, required String place});
}

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.draft,
    required this.composer, // StripComposer
    required this.saver,    // GallerySaver; tests pass a fake
    required this.prefs,    // AppPrefs
    this.now,               // DateTime Function(), defaults to DateTime.now
    this.retakeBuilder,     // Widget Function()?; defaults to the camera screen with the same services
  });
}
```

Keys on the screen: `frame-white`, `frame-black`, `frame-kraft`, `frame-pink`, `place`, `save`, `retake`.

- [ ] **Step 1: Write the gallery saver, its plugin implementation and the fake**

`PluginGallerySaver.saveStrip` calls `SaverGallery.saveImage(jpg, quality: 100, fileName: ..., albumPath: 'Photobooth', skipIfExists: false)` and throws `GallerySaveException` with `result.errorMessage ?? 'Unknown error'` when `result.isSuccess` is false. The file name is `Photobooth_<yyyy-MM-dd>.jpg`, with `_<place>` before the extension when there is a place; the place is reduced to letters, digits and single underscores, cut to 28 characters. `FakeGallerySaver` records the saved byte lists in `saved` and the file names in `fileNames`, and throws `GallerySaveException(failWith)` from `saveStrip` when `failWith` is set.

- [ ] **Step 2: Write the failing result screen tests**

`pumpResultScreen(tester, {retakeBuilder})` pumps `MaterialApp(home: ResultScreen(draft: draft, composer: composer, saver: saver, prefs: prefs, now: () => DateTime(2026, 3, 14), retakeBuilder: retakeBuilder))`, where `draft` is a `StripDraft` of two small JPEGs. The first frame render is async, so start every test with `await tester.pumpAndSettle()`.

```dart
testWidgets('picking a frame redraws the strip and remembers it', (tester) async {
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

testWidgets('Save to photos writes the strip to the gallery', (tester) async {
  await pumpResultScreen(tester);
  await tester.enterText(find.byKey(const Key('place')), 'La Playa');
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('save')));
  await tester.pumpAndSettle();

  expect(saver.fileNames, ['Photobooth_2026-03-14_La_Playa.jpg']);
  expect(find.text('Saved to your photos'), findsOneWidget);
});

testWidgets('a failed save shows the reason and keeps the strip', (tester) async {
  saver.failWith = 'Storage is full';
  await pumpResultScreen(tester);

  await tester.tap(find.byKey(const Key('save')));
  await tester.pumpAndSettle();

  expect(find.textContaining('Storage is full'), findsOneWidget);
  expect(find.byType(RawImage), findsOneWidget);
});

testWidgets('Retake goes back to the camera', (tester) async {
  await pumpResultScreen(tester, retakeBuilder: () => const Scaffold(body: Text('camera again')));

  await tester.tap(find.byKey(const Key('retake')));
  await tester.pumpAndSettle();

  expect(find.text('camera again'), findsOneWidget);
  expect(find.byType(ResultScreen), findsNothing);
});
```

- [ ] **Step 3: Run the result screen tests to verify they fail**

Run: `flutter test test/features/result/result_screen_test.dart`
Expected: FAIL, because `result_screen.dart` does not exist.

- [ ] **Step 4: Implement the result screen**

- State: frame, date (from `now()`), place text, the current preview `ui.Image`, and a 300 ms debounce timer for the place field.
- `initState`: load the saved frame, then render. `dispose`: dispose the preview image and the timer.
- Render: `stripCaption(date: date, place: place)`, then `composer.renderFramedImage(...)`; when the screen is still mounted, swap in the new image and dispose the old one. When the caption is empty of place, the caption is the date alone.
- Layout: the strip preview as a `RawImage` scaled to fit; four frame swatches showing each frame's background colour, the selected one outlined; a date row that opens `showDatePicker` (first date 2000, last date `now()`); a place field limited to `maxPlaceLength` characters; `Save to photos` and `Retake`.
- Save: `renderFramedJpg`, then `saver.saveStrip(jpg, date: date, place: place)`; on success show `Saved to your photos`, on `GallerySaveException` show `Couldn't save: <message>`. The button is disabled while saving.
- Retake: `Navigator.pushReplacement` to `retakeBuilder?.call() ?? CameraScreen(camera: camera, composer: composer, prefs: prefs)`.
- In `camera_screen.dart`, replace the placeholder route with `ResultScreen(draft: draft, composer: composer, saver: PluginGallerySaver(), prefs: prefs)`.

- [ ] **Step 5: Run the tests and the analyzer**

Run: `flutter test`
Expected: all tests pass.
Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 6: Commit**

```powershell
git add lib test
git commit -m "feat: result screen with frames, caption and save to photos"
```

### Task 7: Home screen and app entry

**Files:**
- Create: `lib/features/home/home_screen.dart`
- Modify: `lib/main.dart`
- Test: `test/app_test.dart`

**Interfaces:**
- Consumes: `CameraScreen`, `PluginCameraService`, `CanvasStripComposer`, `AppPrefs`, `loadCaptionFont`.
- Produces: `HomeScreen`, `PhotoboothApp`.

- [ ] **Step 1: Write the failing app test**

```dart
// test/app_test.dart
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
```

- [ ] **Step 2: Run the app test to verify it fails**

Run: `flutter test test/app_test.dart`
Expected: FAIL, because `PhotoboothApp` does not exist.

- [ ] **Step 3: Implement the home screen and the app entry**

`HomeScreen`: a `Scaffold` with the title `Photobooth` and a centred `FilledButton` labelled `Take a strip` that pushes `CameraScreen(camera: PluginCameraService(), composer: const CanvasStripComposer(), prefs: AppPrefs())`.

`main.dart`: `WidgetsFlutterBinding.ensureInitialized()`, `await loadCaptionFont()`, then `runApp(const PhotoboothApp())`. `PhotoboothApp` is a `MaterialApp` titled `Photobooth`, with Material 3 and a black colour seed, whose home is `HomeScreen`.

- [ ] **Step 4: Run the tests, the analyzer and a debug build**

Run: `flutter test`
Expected: all tests pass.
Run: `flutter analyze`
Expected: `No issues found!`
Run: `flutter build apk --debug`
Expected: `Built build\app\outputs\flutter-apk\app-debug.apk`

- [ ] **Step 5: Commit**

```powershell
git add lib test
git commit -m "feat: home screen and app entry"
```

### Task 8: Hand the build to the phone

**Files:**
- Create: `docs/superpowers/checklists/2026-12-12-capture-device-check.md`

**Interfaces:**
- Consumes: the debug APK from Task 7.
- Produces: the hand-check results the spec asks for, from a real Android phone.

- [ ] **Step 1: Build the debug APK**

Run: `flutter build apk --debug`
Expected: `Built build\app\outputs\flutter-apk\app-debug.apk`

- [ ] **Step 2: Write the checklist**

The checklist file lists these checks, one line each, in this order:
1. Install: copy `build\app\outputs\flutter-apk\app-debug.apk` to the phone, open it, and allow "install unknown apps" when asked.
2. Countdown: prop the phone about two metres away, choose 5s, press the shutter, and confirm the digits can be read from there and the first shot fires at 5 seconds (give or take one).
3. Sequence: four shots fire on their own three seconds apart, with "Shot N of 4" and the thumbnails filling in.
4. Cancel: start a 20 second delay, press Cancel, and confirm nothing is shot.
5. Portrait and landscape: the guide is 4:3 in both, and what is inside it is what ends up in the strip.
6. Front camera: the viewfinder looks like a mirror, and the strip matches it. If the viewfinder is already mirrored by the plugin, remove the `Transform.scale` in `camera_screen.dart` and note it here.
7. Low light: the strip is usable in a dim room.
8. Frames: all four render, and the caption shows the date and place.
9. Save: the strip appears in the gallery under Photobooth, and its file is under 2 MB.
10. Retake: it goes back to the camera with the same delay.

- [ ] **Step 3: Hand over**

Give the user the APK path and the checklist path, and ask them to run the checks and report what they see. Wait for their reply.

- [ ] **Step 4: Fix what they report**

Fix each problem they report, re-run `flutter analyze` and `flutter test`, and commit with a message that names what was fixed. If nothing is wrong, record in the checklist that all ten checks passed, and commit that.
