"""Builds the Klippy lockups (horizontal and stacked) from the outlined
Courier Prime wordmark and the wink symbol.

Run with the fontTools venv:
  C:\\...\\logoenv\\Scripts\\python.exe build_lockups.py
"""
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

FONT = Path(r'E:\GitHub\photobooth-app\assets\fonts\CourierPrime-Regular.ttf')
OUT = Path(r'E:\GitHub\photobooth-app\brand\klippy')
INK = '#241C18'

font = TTFont(str(FONT))
glyphs = font.getGlyphSet()
cmap = font.getBestCmap()
hmtx = font['hmtx']

parts, x = [], 0
for ch in 'klippy':
    name = cmap[ord(ch)]
    pen = SVGPathPen(glyphs)
    glyphs[name].draw(pen)
    parts.append((x, pen.getCommands()))
    x += hmtx[name][0]

WM_X0, WM_X1 = 67, 7318      # glyph bounds in font units
WM_Y0, WM_Y1 = -410, 1363    # descender bottom .. ascender top
WM_W, WM_H = WM_X1 - WM_X0, WM_Y1 - WM_Y0

SYMBOL = '''<path fill-rule="evenodd" d="M66 36 H190 A30 30 0 0 1 220 66 V190 A30 30 0 0 1 190 220 H66 A30 30 0 0 1 36 190 V66 A30 30 0 0 1 66 36 Z
      M94 90 A18 18 0 1 0 94 126 A18 18 0 1 0 94 90 Z
      M132 112 Q152 88 172 112 Q152 116 132 112 Z
      M86 150 Q128 196 170 150 Q128 164 86 150 Z"/>'''


def wordmark(tx: float, baseline: float, scale: float) -> str:
    paths = '\n'.join(
        f'<path transform="translate({off} 0)" d="{d}"/>' for off, d in parts)
    return (f'<g transform="translate({tx:.2f} {baseline:.2f}) scale({scale:.5f} -{scale:.5f})" '
            f'fill="{INK}">\n{paths}\n</g>')


def svg(name: str, w: int, h: int, body: str, title: str) -> None:
    (OUT / name).write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}">\n'
        f'  <title>{title}</title>\n{body}\n</svg>\n', encoding='utf-8')
    print(f'wrote {name}')


# Horizontal: symbol left, wordmark right, optically centred in 1024x320.
sym_scale = 0.78125                       # 256 -> 200
sym_x, sym_y = 92, 60
wm_scale = 0.0753
wm_w = WM_W * wm_scale
wm_x = sym_x + 200 + 60                   # 60 units of air after the symbol
wm_baseline = 195                        # puts the x-height mid at ~160
svg('klippy-lockup-horizontal.svg', 1024, 320,
    f'''  <g transform="translate({sym_x} {sym_y}) scale({sym_scale})" fill="{INK}">
    {SYMBOL}
  </g>
  {wordmark(wm_x, wm_baseline, wm_scale)}''',
    'Klippy lockup, horizontal')

# Stacked: symbol above, wordmark below, in 512x512.
sym2 = 0.9
wm2 = 0.0552
wm2_w = WM_W * wm2
svg('klippy-lockup-stacked.svg', 512, 512,
    f'''  <g transform="translate({(512 - 256 * sym2) / 2:.1f} 36) scale({sym2})" fill="{INK}">
    {SYMBOL}
  </g>
  {wordmark((512 - wm2_w) / 2 - WM_X0 * wm2, 432, wm2)}''',
    'Klippy lockup, stacked')
