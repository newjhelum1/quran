#!/usr/bin/env python3
"""Makes the Quran app's wordmark, "القرآن الكريم" in round thuluth, as one outline:
android/app/src/quran/res/raw/calligraphy_path.txt, which both apps draw (the splash's dots flow onto
it, then it fills; ui/Calligraphy.kt, UI/Calligraphy.swift) and the icon (store/icons/quran.html) shows.
The font is used only here, once: the apps carry the path, never the font.

The glyph is U+FC90 of the King Fahd Glorious Quran Printing Complex's surah-name font
(QCF_FullSurah_HD_COLOR, surah_names.ttf). It unites the glyph's contours into one outline, flattens
the curves into lines (the apps read only M, L and Z), and moves it to the origin, 1000 wide. If the
height changes, change Calligraphy.HEIGHT on both platforms.

  python3 -m venv /tmp/qc && /tmp/qc/bin/pip install fonttools skia-pathops
  /tmp/qc/bin/python store/icons/quran_calligraphy.py path/to/surah_names.ttf
"""
import sys
from pathlib import Path

import pathops
from fontTools.pens.basePen import BasePen
from fontTools.ttLib import TTFont

FONT = sys.argv[1]
CODEPOINT = 0xFC90
OUT = Path(__file__).resolve().parents[2] / "android/app/src/quran/res/raw/calligraphy_path.txt"

tt = TTFont(FONT)
glyphs = tt.getGlyphSet()
path = pathops.Path()
glyphs[tt.getBestCmap()[CODEPOINT]].draw(path.getPen(glyphSet=glyphs))
path.simplify(fix_winding=True)


class Flat(BasePen):
    """The outline as polygons, y pointing down: each curve in short straight steps."""

    def __init__(self):
        super().__init__(None)
        self.contours = []

    def _moveTo(self, p):
        self.contours.append([p])

    def _lineTo(self, p):
        self.contours[-1].append(p)

    def _curveToOne(self, a, b, c):
        p0 = self.contours[-1][-1]
        for i in range(1, 9):
            t = i / 8
            u = 1 - t
            self.contours[-1].append(tuple(u**3 * p0[k] + 3 * u * u * t * a[k] + 3 * u * t * t * b[k] + t**3 * c[k] for k in (0, 1)))

    def _qCurveToOne(self, a, b):
        p0 = self.contours[-1][-1]
        for i in range(1, 7):
            t = i / 6
            u = 1 - t
            self.contours[-1].append(tuple(u * u * p0[k] + 2 * u * t * a[k] + t * t * b[k] for k in (0, 1)))


flat = Flat()
path.draw(flat)
xs = [p[0] for c in flat.contours for p in c]
ys = [p[1] for c in flat.contours for p in c]
k = 1000 / (max(xs) - min(xs))
top = max(ys)
OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(" ".join(
    "M" + " L".join(f"{(px - min(xs)) * k:.1f} {(top - py) * k:.1f}" for px, py in c) + " Z" for c in flat.contours
) + "\n")
print(f"{OUT}: 1000 × {(max(ys) - min(ys)) * k:.1f}, {len(flat.contours)} contours, {OUT.stat().st_size} bytes")
