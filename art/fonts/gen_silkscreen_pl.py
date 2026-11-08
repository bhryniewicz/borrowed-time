"""Polskie glify w Silkscreen (Q-004, D83 wariant A): „BT Silkscreen PL”.

Silkscreen-Regular (Jason Kottke, SIL OFL 1.1, **bez Reserved Font Name** – w `OFL_Silkscreen.txt` jest tylko linia
Copyright) ma z polskich liter tylko Ó/ó. Reszta szła z fallbacku Pixelify Sans, którego znaki w 24/32 px mają inną
siatkę i akcent „nad linią” (`WRÓĆ`, `WYJDŹ`, `DŹWIĘK` – `docs/grafika/audyt_M12.md` §3). Ten skrypt robi kopię
Silkscreen pod zmienioną nazwą rodziny (OFL: wersja zmodyfikowana – nazwa inna niż oryginał, ta sama licencja) i
dorysowuje Ą Ć Ę Ł Ń Ś Ź Ż na siatce fontu (1 px fontu = 125 j., wersaliki 5 px, akcenty w wierszach 6–7 jak
w Ó/É, ogonek i kreska w wierszach −1…−2 jak w Ç). Małe ą…ż = te same glify: w Silkscreen małe litery to
wersaliki (`a` ma obrys `A`), a etykiety i tak idą z `uppercase = true`.

Wynik: `assets/fonts/BTSilkscreenPL.ttf` (pełny Silkscreen + 16 znaków PL), licencja `assets/fonts/OFL_BTSilkscreenPL.txt`.
Font wpięty jako `base_font` w `assets/fonts/silkscreen*.tres` (pisze `art/theme/gen_theme.py`), fallback Pixelify
Sans zostaje dla znaków, których Silkscreen nie ma.

Uruchomienie (wymaga fontTools): python3 art/fonts/gen_silkscreen_pl.py [--preview <png>]
"""
import sys
from pathlib import Path

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/fonts/Silkscreen-Regular.ttf"
OUT = ROOT / "assets/fonts/BTSilkscreenPL.ttf"
LICENSE_SRC = ROOT / "assets/fonts/OFL_Silkscreen.txt"
LICENSE_OUT = ROOT / "assets/fonts/OFL_BTSilkscreenPL.txt"
NAME = "BT Silkscreen PL"
PS_NAME = "BTSilkscreenPL-Regular"
PX = 125  # 1 piksel fontu w jednostkach (upm 1000, wersalik 5 px = 625)

# Dodatkowe piksele (kolumna, wiersz; wiersz 0 = linia bazowa, wersalik 0–4) dorysowane na glifie bazowym.
# Akcent ostry = ten sam kształt co w Ó/É (dwa piksele po skosie nad przerwą w wierszu 5),
# ogonek = haczyk pod prawą nogą/belką (wiersze −1, −2 – jak ogon Ç), kropka Ż = 1 px nad środkiem.
NEW = {
    "Aogonek": ("A", [(3, -1), (4, -2)]),  # pod prawą nogą (kol. 4)
    "Cacute": ("C", [(3, 7), (2, 6)]),  # jak Ó (C i O mają tę samą szerokość)
    "Eogonek": ("E", [(2, -1), (3, -2)]),  # pod końcem dolnej belki (kol. 3)
    "Lslash": ("L", [(2, 3), (0, 2)]),  # ukośna kreska przez trzon (kol. 1)
    "Nacute": ("N", [(4, 7), (3, 6)]),  # N ma 7 kol. – akcent nad środkiem
    "Sacute": ("S", [(3, 7), (2, 6)]),
    "Zacute": ("Z", [(3, 7), (2, 6)]),  # jak É (Z i E – 5 kol.)
    "Zdotaccent": ("Z", [(2, 6)]),
}
CMAP = {
    "Aogonek": (0x0104, 0x0105), "Cacute": (0x0106, 0x0107), "Eogonek": (0x0118, 0x0119),
    "Lslash": (0x0141, 0x0142), "Nacute": (0x0143, 0x0144), "Sacute": (0x015A, 0x015B),
    "Zacute": (0x0179, 0x017A), "Zdotaccent": (0x017B, 0x017C),
}


def polygons(gs, name: str) -> list:
    pen = DecomposingRecordingPen(gs)
    gs[name].draw(pen)
    out, cur = [], []
    for op, args in pen.value:
        if op == "moveTo":
            cur = [args[0]]
        elif op == "lineTo":
            cur.append(args[0])
        elif op in ("closePath", "endPath"):
            out.append(cur)
            cur = []
        else:  # Silkscreen ma tylko odcinki – krzywa oznaczałaby inny font
            raise ValueError(f"{name}: {op}")
    return out


def inside(x: float, y: float, polys: list) -> bool:
    hits = 0
    for poly in polys:
        n = len(poly)
        for i in range(n):
            (x1, y1), (x2, y2) = poly[i], poly[(i + 1) % n]
            if (y1 <= y) != (y2 <= y) and x1 + (y - y1) * (x2 - x1) / (y2 - y1) > x:
                hits += 1
    return hits % 2 == 1


def bitmap(gs, name: str, cols: int) -> set:
    polys = polygons(gs, name)
    return {(c, r) for c in range(cols) for r in range(-3, 9)
            if inside(c * PX + PX / 2, r * PX + PX / 2, polys)}


def outline(pixels: set):
    """Obrys z poziomych odcinków pikseli (prostokąty bez nakładania; kontury zgodnie ze wskazówkami – TrueType)."""
    pen = TTGlyphPen(None)
    for r in sorted({p[1] for p in pixels}):
        cols = sorted(c for c, rr in pixels if rr == r)
        runs, start, prev = [], cols[0], cols[0]
        for c in cols[1:]:
            if c != prev + 1:
                runs.append((start, prev))
                start = c
            prev = c
        runs.append((start, prev))
        for a, b in runs:
            x0, x1, y0, y1 = a * PX, (b + 1) * PX, r * PX, (r + 1) * PX
            pen.moveTo((x0, y0))
            pen.lineTo((x0, y1))
            pen.lineTo((x1, y1))
            pen.lineTo((x1, y0))
            pen.closePath()
    return pen.glyph()


def build() -> tuple:
    f = TTFont(SRC)
    assert f["head"].unitsPerEm == 1000
    gs = f.getGlyphSet()
    order = f.getGlyphOrder()
    bitmaps = {}
    for new, (base, extra) in NEW.items():
        adv, lsb = f["hmtx"][base]
        px = bitmap(gs, base, adv // PX) | set(extra)
        assert all(0 <= c < adv // PX - 1 for c, _ in px), new  # ostatnia kolumna = odstęp jak w Silkscreen
        bitmaps[new] = (px, adv)
    glyf = f["glyf"]
    for new, (px, adv) in bitmaps.items():
        if new in order:
            raise SystemExit(f"{new} już jest w Silkscreen – zmień generator")
        order.append(new)
        glyf[new] = outline(px)
        glyf[new].recalcBounds(glyf)
        f["hmtx"][new] = (adv, glyf[new].xMin)
    f.setGlyphOrder(order)
    for table in f["cmap"].tables:
        if table.isUnicode():
            for new, cps in CMAP.items():
                for cp in cps:
                    table.cmap[cp] = new
    f["maxp"].numGlyphs = len(order)
    if "post" in f and hasattr(f["post"], "extraNames"):
        f["post"].formatType = 2.0
    # nazwa zmieniona (OFL §3 – wersja zmodyfikowana pod inną nazwą; Silkscreen nie ma RFN, ale i tak inna nazwa)
    for rec in f["name"].names:
        if rec.nameID in (1, 16):
            rec.string = NAME
        elif rec.nameID == 4:
            rec.string = NAME + " Regular"
        elif rec.nameID == 6:
            rec.string = PS_NAME
        elif rec.nameID == 3:
            rec.string = "1.001;BT;" + PS_NAME
        elif rec.nameID == 5:
            rec.string = "Version 1.001; Silkscreen + Polish glyphs (Borrowed Time)"
    f["name"].setName("Polish glyphs (Aogonek–Zdotaccent) added for Borrowed Time, 2026", 10, 3, 1, 0x409)
    return f, bitmaps


def preview(f: TTFont, path: Path) -> None:
    """Podgląd ×8 tekstu próbnego (PNG bez dodatkowych zależności; kolory bone na void)."""
    import struct
    import zlib
    gs, cm = f.getGlyphSet(), f.getBestCmap()
    lines = ["ĄĆĘŁŃÓŚŹŻ", "WRÓĆ WYJDŹ DŹWIĘK", "ŻĄDŁO ŁAŃCUCH ŚMIEĆ", "ZAŻÓŁĆ GĘŚLĄ JAŹŃ"]
    k, lh = 8, 12
    width = max(sum(f["hmtx"][cm[ord(ch)]][0] // PX for ch in ln) for ln in lines) + 2
    height = lh * len(lines) + 2
    img = [[0] * width for _ in range(height)]
    for li, ln in enumerate(lines):
        x0, base = 1, 1 + li * lh + 9
        for ch in ln:
            g = cm[ord(ch)]
            adv = f["hmtx"][g][0] // PX
            for c, r in bitmap(gs, g, adv):
                img[base - r][x0 + c] = 1
            x0 += adv
    raw = b"".join(b"\x00" + b"".join((b"\xf3\xd8\xd8" if v else b"\x1b\x1a\x1d") * k for v in row)
                   for row in img for _ in range(k))

    def chunk(t: bytes, d: bytes) -> bytes:
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width * k, height * k, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)
    print("podgląd", path)


def main() -> None:
    f, _ = build()
    f.save(OUT)
    lic = LICENSE_SRC.read_text(encoding="utf-8")
    note = ("BT Silkscreen PL – modified version of Silkscreen (Polish glyphs Ą Ć Ę Ł Ń Ś Ź Ż / ą ć ę ł ń ś ź ż added\n"
            "for the game \"Borrowed Time\", 2026). Silkscreen declares no Reserved Font Name; the modified font is\n"
            "nevertheless distributed under a different family name, as required for Modified Versions.\n"
            "Original: Copyright 2001 The Silkscreen Project Authors (https://github.com/googlefonts/silkscreen)\n\n")
    LICENSE_OUT.write_text(note + lic, encoding="utf-8")
    print("zapisano", OUT.relative_to(ROOT), "+", LICENSE_OUT.relative_to(ROOT))
    if "--preview" in sys.argv:
        preview(TTFont(OUT), Path(sys.argv[sys.argv.index("--preview") + 1]))


if __name__ == "__main__":
    main()
