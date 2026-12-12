"""Outlines the Klippy wordmark from the app's own Courier Prime font.

Writes klippy-wordmark.svg and prints the per-glyph path data for reuse in
the lockups. Run with the fontTools venv:
  C:\\...\\logoenv\\Scripts\\python.exe outline_wordmark.py
"""
from pathlib import Path

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

FONT = Path(r'E:\GitHub\photobooth-app\assets\fonts\CourierPrime-Regular.ttf')
OUT = Path(r'E:\GitHub\photobooth-app\brand\klippy\klippy-wordmark.svg')
TEXT = 'klippy'
INK = '#241C18'

font = TTFont(str(FONT))
glyphs = font.getGlyphSet()
cmap = font.getBestCmap()
hmtx = font['hmtx']

parts, x = [], 0
for ch in TEXT:
    name = cmap[ord(ch)]
    pen = SVGPathPen(glyphs)
    glyphs[name].draw(pen)
    parts.append((x, pen.getCommands()))
    x += hmtx[name][0]

union = None
for (offset, _), ch in zip(parts, TEXT):
    bp = BoundsPen(glyphs)
    glyphs[cmap[ord(ch)]].draw(bp)
    x0, y0, x1, y1 = bp.bounds
    box = (x0 + offset, y0, x1 + offset, y1)
    union = box if union is None else (
        min(union[0], box[0]), min(union[1], box[1]),
        max(union[2], box[2]), max(union[3], box[3]))

xmin, ymin, xmax, ymax = union
pad = 24
w, h = xmax - xmin + 2 * pad, ymax - ymin + 2 * pad
paths = '\n    '.join(
    f'<path transform="translate({offset} 0)" d="{d}"/>' for offset, d in parts)

svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="{xmin - pad} {-ymax - pad} {w} {h}">
  <title>Klippy wordmark</title>
  <!-- Courier Prime outlines; the font is OFL and lives in assets/fonts. -->
  <g transform="scale(1 -1)" fill="{INK}">
    {paths}
  </g>
</svg>
'''
OUT.write_text(svg, encoding='utf-8')
print(f'wrote {OUT}')
print(f'bbox {xmin} {ymin} {xmax} {ymax}')
for offset, d in parts:
    print(f'OFFSET {offset} PATH {d}')
