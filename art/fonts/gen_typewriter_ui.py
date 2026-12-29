"""Kroje napisów gry z fontu licznika czasu (Special Elite, Apache 2.0) – autor 29.12.2026: „wszędzie, gdzie jest
pikselowy font, zmień na ten, którym jest napisany timer”.

Special Elite wprost nie pasuje do pól ustawionych pod dawne kroje pikselowe: ma inną wysokość linii, inny środek
wersalika, a etykiety polegały na tym, że Silkscreen rysuje małe litery jak wielkie. Skrypt nie zmienia kształtu
liter, tylko:

- `BTEliteCaps.ttf` (etykiety, liczby, przyciski): małe litery rysują się jako WIELKIE, glify ×1,1, metryki pionowe
  i środek wersalika jak w dawnym BT Silkscreen PL – napisy zostają na swoich miejscach w pudełkach;
  cyfry mają w obu plikach jedną szerokość;
- `BTEliteText.ttf` (zdania): małe i wielkie litery, metryki jak w dawnym Pixelify Sans.

Wpięte w `assets/fonts/elite_*.tres` (pisze `art/theme/gen_theme.py`). Druki firmy zostają przy `typewriter*.tres`.

Uruchomienie (wymaga fontTools): python3 art/fonts/gen_typewriter_ui.py   (potem: godot --headless --import)
"""
from __future__ import annotations

import sys
from pathlib import Path

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/fonts/SpecialElite-Regular.ttf"
# nazwa pliku: (rodzina, skala glifów, przesunięcie w dół [em], ascent [em], descent [em], małe jak wielkie)
FONTS = {
    "BTEliteCaps.ttf": ("BT Elite Caps", 1.1, 0.07, 1.03, 0.28, True),
    "BTEliteText.ttf": ("BT Elite Text", 1.0, 0.035, 0.92, 0.28, False),
}

SPACE = 1.3  # szerokość odstępu między wyrazami w etykietach


def build(out: Path, name: str, k: float, down: float, asc: float, desc: float, caps: bool) -> None:
    f = TTFont(SRC)
    upm = f["head"].unitsPerEm
    glyphs = f.getGlyphSet()
    new = {}
    for gn in f.getGlyphOrder():
        rec = DecomposingRecordingPen(glyphs)
        glyphs[gn].draw(rec)
        pen = TTGlyphPen(None)
        rec.replay(TransformPen(pen, (k, 0, 0, k, 0, -down * upm)))
        new[gn] = pen.glyph()
    for gn, g in new.items():
        f["glyf"][gn] = g
        g.recalcBounds(f["glyf"])
        f["hmtx"][gn] = (round(f["hmtx"][gn][0] * k), getattr(g, "xMin", 0) if g.numberOfContours else 0)
    for tag in ("fpgm", "prep", "cvt ", "hdmx", "VDMX", "LTSH", "DSIG", "GSUB", "GPOS", "kern"):
        if tag in f:
            del f[tag]  # hinty i kerning liczone dla starych współrzędnych
    digits = [f.getBestCmap()[ord(c)] for c in "0123456789"]
    cell = max(f["hmtx"][gn][0] for gn in digits)
    for gn in digits:  # stałe pole cyfry (jak w liczniku czasu): odliczanie nie zmienia szerokości płytek
        pen = TTGlyphPen(None)
        dx = round((cell - f["hmtx"][gn][0]) / 2)
        new[gn].draw(TransformPen(pen, (1, 0, 0, 1, dx, 0)), f["glyf"])
        f["glyf"][gn] = g = pen.glyph()
        g.recalcBounds(f["glyf"])
        f["hmtx"][gn] = (cell, g.xMin)
    if caps:
        space = f.getBestCmap()[32]
        f["hmtx"][space] = (round(f["hmtx"][space][0] * SPACE), 0)  # wersaliki 16 px zlewały się w jeden wyraz
        for t in f["cmap"].tables:
            for cp in list(t.cmap):
                up = chr(cp).upper()
                if len(up) == 1 and ord(up) != cp and ord(up) in t.cmap:
                    t.cmap[cp] = t.cmap[ord(up)]
    h, o = f["hhea"], f["OS/2"]
    h.ascent, h.descent, h.lineGap = round(asc * upm), -round(desc * upm), 0
    o.sTypoAscender, o.sTypoDescender, o.sTypoLineGap = h.ascent, h.descent, 0
    o.usWinAscent, o.usWinDescent = h.ascent, -h.descent
    for rec in f["name"].names:
        if rec.nameID in (1, 4, 16):
            rec.string = name
        elif rec.nameID == 6:
            rec.string = name.replace(" ", "")
        elif rec.nameID == 3:
            rec.string = name + " (Special Elite, Apache 2.0, modified)"
    f.save(out)
    print(out.name, out.stat().st_size)


def main() -> int:
    where = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets/fonts"
    for file, spec in FONTS.items():
        build(where / file, *spec)
    return 0


if __name__ == "__main__":
    sys.exit(main())
