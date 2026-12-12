# Klippy: logo guidelines (compact)

## 1. The logo

- **Idea:** a photo frame that winks at you: one open eye, one closed, a smile. It is about the two
  people in the booth, not the camera hardware.
- **Versions:** horizontal lockup · stacked lockup · symbol only · wordmark only.
- **Files:** `brand/klippy/*.svg` are the masters. `brand/klippy/exports/` holds the web/PWA icon
  set. Android launcher icons live in `android/app/src/main/res/mipmap-*/ic_launcher.png`.

## 2. Clear space

Keep a clear zone of **1 × the frame's border thickness** (30/256 of the symbol width) around the
logo on all sides. The zone scales with the logo: never use a fixed distance.

## 3. Minimum size

| Version | Screen | Print |
|---|---|---|
| Horizontal lockup | 96 px wide | 25 mm wide |
| Symbol | 16 px (`klippy-symbol-small.svg` at 24 px and below) | 6 mm |

## 4. Colour

| Name | HEX | RGB | CMYK |
|---|---|---|---|
| Ink | #241C18 | 36, 28, 24 | 0, 22, 33, 86 |
| Cream | #FFF6EE | 255, 246, 238 | 0, 4, 7, 0 |
| Vermilion | #E4572E | 228, 87, 46 | 0, 62, 80, 11 |

Pantone matches to be confirmed at print time.

**Approved logo/background pairs:** ink on cream · ink on white · cream on vermilion (app icon) ·
white on ink · black on white. On photos, use the cream or white version on a calm area.

## 5. Typography

- Wordmark and strip captions: **Courier Prime** (SIL Open Font License, `assets/fonts/`). The
  wordmark is outlined from it; never retype it.
- App UI: Material defaults.

## 6. Don'ts

Don't stretch or squash · don't recolour outside the palette · don't rotate · don't add shadows,
outlines, gradients or effects · don't rearrange or resize the parts of a lockup · don't place it on
busy backgrounds without a container · don't recreate the wordmark by typing it.

## 7. Contact

Master files: `E:\GitHub\photobooth-app\brand\klippy`.
