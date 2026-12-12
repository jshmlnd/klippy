# Device check: capture and strip (2026-12-12)

Run on a real Android phone with the debug APK.

- [ ] 1. Install: copy `build\app\outputs\flutter-apk\klippy.apk` to the phone, open it, and allow "install unknown apps" when asked.
- [ ] 2. Countdown: prop the phone about two metres away, choose 5s, press the shutter, and confirm the digits can be read from there and the first shot fires at 5 seconds (give or take one).
- [ ] 3. Sequence: four shots fire on their own three seconds apart, with "Shot N of 4" and the thumbnails filling in.
- [ ] 4. Cancel: start a 20 second delay, press Cancel, and confirm nothing is shot.
- [ ] 5. Portrait and landscape: the guide matches the chosen layout's photo shape in both, and what is inside it is what ends up in the strip.
- [ ] 6. Front camera: the viewfinder looks like a mirror, and the strip matches it. If the viewfinder is already mirrored by the plugin, remove the `Transform.scale` in `camera_screen.dart` and note it here.
- [ ] 7. Low light: the strip is usable in a dim room.
- [ ] 8. Frames: all four render, and the caption shows the date and place.
- [ ] 9. Save: the strip appears in the gallery under Klippy, and its file is under 2 MB.
- [ ] 10. Retake: it goes back to the camera with the same delay.
11. Layouts: pick each of the four layouts, take a strip, and confirm the saved image has the right shape (2x6 strip or 4x6 sheet) and prints without cropping.
