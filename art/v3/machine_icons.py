#!/usr/bin/env python3
"""Pikselowe ikony Maszyn w barwach palety (22.12.2026) -> assets/ui/machines/icons/.

Użycie: python3 art/v3/machine_icons.py [katalog_wyjścia]

Źródło: pierwsza klatka taśm `assets/anim/machine_*/…_work.png` (bryła bez czarnej podstawy); Szklana Ścieżka
ułożona z pikseli wg `art/v5_machines/src/glass-path-source.png`. Pliki źródłowe zostają nietknięte: kadr, rozjaśnienie i uproszczenie
powstają w pamięci, dalej przepis `pixelize_palette.py` i kilka pikseli drobnych detali (klucze, wskazówki, kolce).
Wynik: `icon_machine_<id>.png` 128×128 (siatka 42 ×3 od piksela 1,1, stopy u dołu) – ostro w polach 128, 256 i 128/3.
"""
import os
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixelize_palette import ROOT, _palette, pixelize  # noqa: E402

GRID, PX, CANVAS = 40, 3, 128
SIDE = GRID + 2
# id Maszyny -> (nazwa taśmy, kadr w klatce 192×192)
SRC = {
    "sand_cage": ("sand_cage", (0, 0, 192, 141)),
    "acid_vat": ("acid_vat", (33, 20, 160, 141)),
    "iron_maiden": ("iron_maiden", (0, 0, 192, 141)),
    "great_wheel": ("rack", (0, 0, 192, 141)),
    "key_chest": ("key_box", (0, 0, 142, 141)),
    "blood_jar": ("blood_jar", (0, 0, 192, 141)),
    "clock_collar": ("clock_collar", (0, 0, 192, 141)),
    "coil_of_fate": ("tesla_coil", (0, 0, 192, 141)),
    "cage_of_shame": ("gibbet", (88, 0, 192, 141)),
    "needle_chair": ("needle_chair", (0, 0, 192, 141)),
    "breath_chamber": ("breath_chamber", (0, 0, 192, 141)),
    "glass_walk": ("glass_path", (0, 0, 192, 141)),
}


def levels(im: Image.Image, gamma: float = 0.72, gain: float = 1.2) -> Image.Image:
    """Rozjaśnia ciemny metal do odcieni ash-light/panel, prawie czarny tusz zostaje."""
    a = np.asarray(im).astype(float).copy()
    lum = a[..., :3].max(-1, keepdims=True)
    new = 255 * np.clip((lum - 14) / 241, 0, 1) ** gamma * gain
    k = np.where(lum > 20, np.minimum(new, 250) / np.maximum(lum, 1), 1)
    a[..., :3] = np.clip(a[..., :3] * k, 0, 255)
    return Image.fromarray(a.astype("uint8"), "RGBA")


def redden(im: Image.Image, box: tuple, dark: float = 1.0) -> None:
    """Jasne/cieliste piksele w polu -> czerwień o tej samej jasności (zieleń i metal bez zmian)."""
    a = np.asarray(im).astype(float).copy()
    x0, y0, x1, y1 = box
    p = a[y0:y1, x0:x1]
    r, g, b = p[..., 0], p[..., 1], p[..., 2]
    m = (r > g + 8) & (r > b) & (r > 60)
    for ch, f in ((0, 0.95 * dark), (1, 0.12 * dark), (2, 0.12 * dark)):
        p[..., ch] = np.where(m, r * f, p[..., ch])
    im.paste(Image.fromarray(a.astype("uint8"), "RGBA"))


def source(mid: str) -> Image.Image:
    name, box = SRC[mid]
    im = Image.open(os.path.join(ROOT, "assets/anim/machine_%s/machine_%s_work.png" % (name, name)))
    im = im.convert("RGBA").crop((0, 0, 192, 192))
    if mid == "acid_vat":  # bez belki i słupów – sama kadź z rusztem
        for r in ((0, 0, 64, 85), (127, 0, 192, 85)):
            im.paste((0, 0, 0, 0), r)
    return levels(im.crop(box), *((0.6, 1.7) if mid == "cage_of_shame" else ()))


def stamp(a: np.ndarray, pal: dict, rows: list, x: int, y: int, key: dict) -> None:
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in key:
                a[y + j, x + i, :3] = pal[key[ch]]
                a[y + j, x + i, 3] = 255


KEYS = {"o": "ink", "v": "void", "p": "panel", "a": "ash-light", "f": "flesh", "d": "flesh-dark", "s": "bone-shade",
    "b": "bone", "r": "alarm", "B": "blood", "S": "scab", "D": "scab-dark", "g": "grace", "G": "grace-dark"}
MASK = [".bbbbb.", "bbbbbbs", "boobooS", "boobooS", "brbbbrs", "brbobBs", "sbbbbs.", ".booos.", ".sbbs..", "..ss..."]
SKULL = [".bbbbb.", "bbbbbbs", "boobooS", "boobooS", "bbbobbs", ".bsbsb.", ".b.b.s."]
KEY = [".b.", "b.b", "b.b", ".b.", ".b.", ".bs", ".b.", ".bs"]
HEART = [".b.b.", "bbbbs", "bbobs", ".bos.", "..s.."]
DIAL = ["...aaaaaaa...", "..abbbobbbda.", ".abbbbbbbbbda", "abbbbbbbobbsd", "abbbbbbobbbsd", "abbbbbobbbbsd",
    "abobbbrobbosd", "abbbbbbbobbsd", "abbbbbbbbosdd", "abbbbbbbbbsdd", ".adbbbbbbsda.", "..adsbobsda..", "...aaaaaaa..."]
COLLAR = ["...f.f.f.f...", "..fffffffff..", ".fdDDDDDDDdf.", "ffDrDbDbDrDff", ".fDDDDDDDDDf.", "ffDbDrDrDbDff",
    ".fdDDDDDDDdf.", "..ddddddddd..", "...d.B.d.B...", ".....r......."]
WHEEL = ["....fff....", ".b.faoaf.b.", "..fo.a.of..", ".fo.oao.of.", "fao.oao.oaf", "faaaabaaaaf", "fao.oao.oaf",
    ".fo.oao.of.", "..fo.a.of..", ".b.faoaf.b.", "....fff...."]
PANE = ["aaaapppbp", "aaapppbpp", "aapppbppa", "apppbbppa", "ppbbppbpa", "pbpppppba", "bpppppppb", "pppppppap",
    "ppppppaap", "pppppaaap"]
POST = ["..b..", "..b..", "..bf.", ".bff.", ".bfd.", ".bfd.", ".ffd.", "vvvvv", ".bfd.", ".bfd.", ".ffd.", ".ffd.", ".ffd.",
    ".ffd.", ".ffd.", ".ffd.", ".ffd.", ".ffd.", ".ffd.", "bfffd", "fvfvd", "ffffd", "fvfvd", "ddddd", ".ddd.", ".ddd."]


def details(mid: str, a: np.ndarray, pal: dict) -> None:
    """Drobne detale, które giną w pomniejszeniu (współrzędne w siatce 42×42)."""
    def put(rows: list, x: int, y: int) -> None:
        stamp(a, pal, rows, x, y, KEYS)

    def fill(ch: str, x0: int, y0: int, x1: int, y1: int) -> None:
        put([ch * (x1 - x0)] * (y1 - y0), x0, y0)

    if mid == "iron_maiden":
        for x0, y0, x1, y1 in ((18, 4, 23, 18), (17, 5, 24, 17), (16, 7, 25, 14)):
            fill("o", x0, y0, x1, y1)
        put(MASK, 17, 6)
    elif mid == "key_chest":
        fill("B", 8, 13, 36, 27)
        fill("S", 32, 13, 36, 27)
        fill("S", 8, 25, 36, 27)
        fill("d", 7, 13, 36, 14)
        for i in range(5):
            put(KEY, 9 + i * 5, 14 + i % 2)
            fill("S", 10 + i * 5, 22 + i % 2, 11 + i * 5, 24)
        put(HEART, 20, 32)
    elif mid == "blood_jar":
        fill("B", 12, 27, 28, 37)
        fill("S", 23, 27, 28, 37)
        fill("r", 12, 27, 28, 28)
        fill("r", 13, 29, 14, 35)
        put(["b", "b", "b"], 15, 29)
        for y in range(29, 37, 3):
            put(["bb"], 26, y)
    elif mid == "clock_collar":
        put(DIAL, 2, 8)
        put(COLLAR, 27, 30)
    elif mid == "great_wheel":
        put(WHEEL, 29, 23)
    elif mid == "cage_of_shame":
        put(SKULL, 16, 24)
        put(["B...B", "r...B", "B...."], 17, 34)
    elif mid == "needle_chair":
        fill("a", 6, 11, 27, 30)
        fill("p", 22, 11, 27, 30)
        for j in range(5):
            for i in range(5 if j % 2 else 6):
                x, y = 7 + i * 4 - (0 if j % 2 == 0 else -2), 12 + j * 4
                if x < 27:
                    put(["b", "o"], x, y)
        for x, y, n in ((11, 13, 3), (19, 13, 4), (17, 17, 4), (13, 25, 3), (23, 21, 4)):
            put(["r"] + ["B"] * (n - 1), x, y)
    elif mid == "acid_vat":
        a[:6, :18] = 0
        a[:6, 23:] = 0
    elif mid == "glass_walk":  # źródło jest zbyt drobne – ta sama bryła ułożona z pikseli od nowa
        a[:] = 0
        fill("d", 5, 25, 37, 26)
        fill("f", 5, 24, 37, 25)
        fill("p", 5, 26, 37, 36)
        for x in (6, 17, 27):
            put(PANE if x != 17 else [r[::-1] for r in PANE], x, 26)
        for x in (15, 26):
            fill("f", x, 23, x + 1, 39)
            fill("d", x + 1, 23, x + 2, 39)
            put(["b"], x, 37)
        put(["f" * 32, "d" * 32, "a" * 32], 5, 36)
        for x in (15, 26):
            put(["bd", "fd", "fd"], x, 36)
        for x in (1, 36):
            put(POST, x, 14)
        put(["B...", "BB..", "BBB.", "BBBB", "SBBB", ".S.B", "...B"], 6, 32)
        put(["...B", "..BB", ".BBB", "BBBB", "BSBB", "B.S."], 32, 32)
        put(["BBB", "BB.", "B.."], 17, 26)
        put([".B.", "BrB", ".B."], 30, 30)
        solid = a[..., 3] > 0
        ring = np.asarray(Image.fromarray(a[..., 3]).filter(ImageFilter.MaxFilter(3))) > 0
        a[ring & ~solid] = [*pal["void"], 255]


def build(mid: str, out: str) -> None:
    names, cols, _red = _palette()
    pal = dict(zip(names, cols.astype("uint8")))
    im = source(mid)
    im = im.crop(im.getbbox())
    if mid == "acid_vat":
        redden(im, (0, int(im.height * 0.66), im.width, im.height))
    with tempfile.TemporaryDirectory() as tmp:
        im.save(tmp + "/s.png")
        pixelize(tmp + "/s.png", tmp + "/d.png", GRID, 1, SIDE)
        a = np.asarray(Image.open(tmp + "/d.png")).copy()
    for dark, light in (("ink", "void"), ("void-deep", "void-2")):  # czerń tuszu nie może znikać na ciemnym tle
        a[(a[..., :3] == pal[dark]).all(-1) & (a[..., 3] > 0), :3] = pal[light]
    ys = np.nonzero(a[..., 3].any(1))[0]
    a = np.roll(a, SIDE - 1 - ys.max(), 0)  # stopy u dołu
    details(mid, a, pal)
    small = Image.fromarray(a, "RGBA")
    big = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    big.paste(small.resize((SIDE * PX, SIDE * PX), Image.NEAREST), (1, 1))
    big.save("%s/icon_machine_%s.png" % (out, mid))


def main() -> None:
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "assets/ui/machines/icons")
    os.makedirs(out, exist_ok=True)
    for mid in SRC:
        build(mid, out)


if __name__ == "__main__":
    main()
