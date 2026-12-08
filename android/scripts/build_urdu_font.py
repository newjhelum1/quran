"""Builds assets/fonts/NotoNastaliqUrdu.ttf, the app's Urdu font.

Noto Nastaliq Urdu replaced Jameel Noori Nastaleeq (7 MB of a 13 MB APK) in
December 2026. Used as is, Noto draws about 1.6x wider and 1.8x taller than
Jameel Noori, and its line box is 2.5 em against Jameel's 1.4, so every Urdu
screen would grow. This makes it sit like the old font:

- fixes the variable font at its regular weight (wght 400),
- scales it to 72% by raising unitsPerEm (outlines and GPOS stay in font units),
- sets the line box to 1.6 em (1.15 above, 0.45 below the baseline); the
  win metrics keep Noto's own tall values so nothing is clipped.

Usage:
  pip install fonttools
  curl -L -o NotoNastaliqUrdu-VF.ttf \
    "https://github.com/google/fonts/raw/main/ofl/notonastaliqurdu/NotoNastaliqUrdu%5Bwght%5D.ttf"
  python3 android/scripts/build_urdu_font.py NotoNastaliqUrdu-VF.ttf

The font is under the SIL Open Font License 1.1 (no reserved font name), which
allows this modified copy; it is credited in android/app/src/main/res/raw/licenses.json.
"""
import sys
import os

from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

SCALE = 0.72
ASCENT_EM = 1.15
DESCENT_EM = 0.45
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "app", "src", "main", "assets", "fonts", "NotoNastaliqUrdu.ttf")


def main(source: str) -> None:
    font = instancer.instantiateVariableFont(TTFont(source), {"wght": 400})
    upm = round(font["head"].unitsPerEm / SCALE)
    font["head"].unitsPerEm = upm
    ascent, descent = round(ASCENT_EM * upm), round(DESCENT_EM * upm)
    font["hhea"].ascent, font["hhea"].descent, font["hhea"].lineGap = ascent, -descent, 0
    os2 = font["OS/2"]
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = ascent, -descent, 0
    font.save(OUT)
    print(f"{OUT}: unitsPerEm {upm}, ascent {ascent}, descent {descent}")


if __name__ == "__main__":
    main(sys.argv[1])
