#!/usr/bin/env python3
"""Pikselowe ikony Maszyn w barwach palety (22.12.2026) -> assets/ui/machines/icons/.

Użycie: python3 art/v3/machine_icons.py [katalog_wyjścia]

Źródło: pierwsza klatka taśm `assets/anim/machine_*/…_work.png` (bryła bez czarnej podstawy); Szklana Ścieżka
ułożona z pikseli wg `art/v5_machines/src/glass-path-source.png`. Pliki źródłowe zostają nietknięte: kadr, rozjaśnienie i uproszczenie
powstają w pamięci, dalej przepis `pixelize_palette.py` i kilka pikseli drobnych detali (klucze, wskazówki, kolce).
Wielki Kołowrót, Cewka Losu i Klatka z Piaskiem są narysowane od zera (`HAND`) – źródło nie czytało się w gnieździe.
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
    "b": "bone", "r": "alarm", "B": "blood", "S": "scab", "D": "scab-dark", "g": "grace", "G": "grace-dark",
    "w": "wall-seam"}
MASK = [".bbbbb.", "bbbbbbs", "boobooS", "boobooS", "brbbbrs", "brbobBs", "sbbbbs.", ".booos.", ".sbbs..", "..ss..."]
SKULL = [".bbbbb.", "bbbbbbs", "boobooS", "boobooS", "bbbobbs", ".bsbsb.", ".b.b.s."]
KEY = [".b.", "b.b", "b.b", ".b.", ".b.", ".bs", ".b.", ".bs"]
HEART = [".b.b.", "bbbbs", "bbobs", ".bos.", "..s.."]
DIAL = ["...aaaaaaa...", "..abbbobbbda.", ".abbbbbbbbbda", "abbbbbbbobbsd", "abbbbbbobbbsd", "abbbbbobbbbsd",
    "abobbbrobbosd", "abbbbbbbobbsd", "abbbbbbbbosdd", "abbbbbbbbbsdd", ".adbbbbbbsda.", "..adsbobsda..", "...aaaaaaa..."]
COLLAR = ["...f.f.f.f...", "..fffffffff..", ".fdDDDDDDDdf.", "ffDrDbDbDrDff", ".fDDDDDDDDDf.", "ffDbDrDrDbDff",
    ".fdDDDDDDDdf.", "..ddddddddd..", "...d.B.d.B...", ".....r......."]
PANE = ["aaaapppbp", "aaapppbpp", "aapppbppa", "apppbbppa", "ppbbppbpa", "pbpppppba", "bpppppppb", "pppppppap",
    "ppppppaap", "pppppaaap"]
POST = ["..b..", "..b..", "..bf.", ".bff.", ".bfd.", ".bfd.", ".ffd.", "vvvvv", ".bfd.", ".bfd.", ".ffd.", ".ffd.", ".ffd.",
    ".ffd.", ".ffd.", ".ffd.", ".ffd.", ".ffd.", ".ffd.", "bfffd", "fvfvd", "ffffd", "fvfvd", "ddddd", ".ddd.", ".ddd."]


def outline(a: np.ndarray, pal: dict) -> None:
    solid = a[..., 3] > 0
    ring = np.asarray(Image.fromarray(a[..., 3]).filter(ImageFilter.MaxFilter(3))) > 0
    a[ring & ~solid] = [*pal["void"], 255]


def great_wheel(put, fill, dot) -> None:
    """Łoże z czterema szpikulcami (bryła z Piwnicy), za nim wielkie koło, które je naciąga."""
    cx, cy, rad = 20.5, 14.5, 13.4
    for y in range(42):
        for x in range(42):
            dx, dy = x - cx, y - cy
            r = (dx * dx + dy * dy) ** 0.5
            if rad - 3.4 <= r <= rad:  # obręcz: światło z lewej-góry
                k = -(dx + dy) / r
                dot("b" if k > 1.05 else "s" if k > 0.35 else "f" if k > -0.6 else "d", x, y)
                if r < rad - 2.4:
                    dot("d", x, y)
            elif r < rad:
                a = (np.degrees(np.arctan2(dy, dx)) + 360) % 45
                if min(a, 45 - a) * np.pi / 180 * r < 0.95:
                    dot("s" if dx + dy < 0 else "f", x, y)
            if r < 3.4:
                dot("a" if r > 2.2 else ("r" if r < 1.2 else "S"), x, y)
    for a in range(0, 180, 45):  # kajdany na górnej połowie obręczy
        x, y = round(cx + 11.7 * np.cos(np.radians(a + 22.5))), round(cy - 11.7 * np.sin(np.radians(a + 22.5)))
        put(["oo", "oo"], int(x), int(y))
    fill("a", 2, 27, 40, 28)  # łoże
    fill("p", 2, 28, 40, 35)
    fill("w", 2, 33, 40, 35)
    fill("f", 2, 26, 40, 27)
    fill("a", 2, 28, 3, 35)
    for x in (2, 11, 28, 37):  # szpikulce
        put([".b.", ".b.", "bsf", "fsd", "ddd", "aap"], x, 21)
    for x in (4, 34):  # nogi z krwawymi obejmami
        put(["aap"] * 7 + ["ffd"], x, 34)
        put(["rBS", "BBS"], x, 36)
    fill("d", 7, 38, 34, 39)
    fill("S", 14, 39, 28, 40)
    put(["....rBBBBB..", ".rBBBBBBBBBS", "..BBrBBBSBS.", "...B.BBS.B..", "...B..B..S..", "......B....."], 16, 26)
    for x, y in ((9, 31), (31, 30), (24, 38), (12, 30)):
        dot("B", x, y)


COIL = ["..bbb..", ".bbbbs.", ".bbssf.", "..sfd..", "..aap..", "fffffff", "ddddddd", ".bbssf.", ".ddddd.", ".bbssf.", ".ddddd.",
    ".bbssf.", ".ddddd.", ".bbssf.", ".ddddd.", ".bbssf.", ".ddddd.", ".bbssf.", ".ddddd.", "fffffff", "aaaappp", "aaaappp",
    "aaaappp", "ddddddd"]
CHAIR = ["....aaaaaaaa....", "...aaaaaaaapp...", "...apppppppop...", "...apbbbbbpop...", "...apbobobpop...",
    "...apbbobbpop...", "...app.bsppop...", "...appppppPop...", "...aBBBBBBBSp...", "...aprrrrrpop...", "fffapppppppofff",
    "dffapppppppoffd", ".d.aBBBBBBBSp.d.", ".d.appppppppp.d.", "ffffffffffffffff", "dddddddddddddddd", ".aa..........pp.",
    ".aa...BBB....pp.", ".aa....B.....pp.", "aaaa........pppp"]
BOLT = [(5, 16), (7, 11), (9, 13), (12, 6), (14, 9), (17, 3), (20, 7), (23, 2), (26, 8), (29, 5), (31, 12), (34, 10),
    (36, 16)]


def coil_of_fate(put, fill, dot) -> None:
    """Fotel między dwiema cewkami; nad głową przeskakuje łuk prądu."""
    put(COIL, 1, 18)
    put(COIL, 34, 18)
    put([r.replace("P", "p") for r in CHAIR], 13, 22)
    path = []
    for (x0, y0), (x1, y1) in zip(BOLT, BOLT[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0))
        path += [(round(x0 + (x1 - x0) * k / n), round(y0 + (y1 - y0) * k / n)) for k in range(n + 1)]
    for dx, dy, ch in ((1, 1, "G"), (0, 1, "g"), (-1, 0, "g"), (0, 0, "b")):  # łuk: jasny rdzeń, zielona obwódka
        for x, y in path:
            dot(ch, x + dx, y + dy)
    for x, y in ((20, 11), (21, 13), (20, 15), (21, 17), (20, 19)):  # iskra schodzi do fotela
        dot("g", x, y)


def sand_cage(put, fill, dot) -> None:
    """Klatka pod lejem klepsydry: piasek sypie się z góry i zasypuje czaszkę w środku."""
    fill("f", 13, 0, 29, 1)
    fill("d", 13, 1, 29, 2)
    for i in range(6):  # lej ze szkłem i piaskiem
        fill("a", 15 + i, 2 + i, 27 - i, 3 + i)
        if i > 0:
            fill("s" if i > 1 else "b", 16 + i, 2 + i, 26 - i, 3 + i)
    fill("f", 2, 8, 40, 9)
    fill("a", 2, 9, 40, 11)
    fill("p", 2, 11, 40, 12)
    fill("o", 4, 12, 38, 38)
    fill("v", 5, 12, 37, 37)
    fill("b", 20, 8, 22, 33)  # strumień
    fill("s", 21, 8, 22, 33)
    top = [31, 30, 30, 29, 28, 27, 26, 25, 25, 24, 23, 22, 21, 21, 20, 19, 19, 20, 20, 21, 22, 23, 23, 24, 25, 26, 26, 27, 28,
        29, 30, 30]
    for i, y in enumerate(top):
        x = 5 + i
        fill("s", x, y, x + 1, 38)
        dot("b", x, y)
        fill("f", x, 35, x + 1, 38)
        if (x * 7) % 5 == 0:
            dot("f", x, y + 4)
        if (x * 3) % 7 == 0:
            dot("b", x, y + 6)
    put(SKULL[:6], 13, 23)
    put(["b.b", "bbs", "sbs"], 31, 26)  # dłoń wystaje z piasku
    for x in (3, 11, 19, 28, 37):  # kraty
        if x == 19:
            continue
        fill("a", x, 12, x + 1, 38)
        fill("p", x + 1, 12, x + 2, 38)
    fill("a", 3, 12, 4, 38)
    fill("f", 2, 38, 40, 39)
    fill("d", 2, 39, 40, 40)
    fill("a", 1, 40, 41, 41)
    fill("p", 1, 41, 41, 42)
    for x in (4, 20, 36):
        dot("b", x, 9)
    for x, y, n in ((13, 11, 4), (32, 11, 3)):
        put(["r"] + ["B"] * (n - 1), x, y)


HAND = {"great_wheel": great_wheel, "coil_of_fate": coil_of_fate, "sand_cage": sand_cage}


def details(mid: str, a: np.ndarray, pal: dict) -> None:
    """Drobne detale, które giną w pomniejszeniu (współrzędne w siatce 42×42)."""
    def put(rows: list, x: int, y: int) -> None:
        stamp(a, pal, rows, x, y, KEYS)

    def fill(ch: str, x0: int, y0: int, x1: int, y1: int) -> None:
        put([ch * (x1 - x0)] * (y1 - y0), x0, y0)

    if mid in HAND:
        a[:] = 0
        HAND[mid](put, fill, lambda ch, x, y: put([ch], x, y) if 0 <= x < SIDE and 0 <= y < SIDE else None)
        outline(a, pal)
    elif mid == "iron_maiden":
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
        outline(a, pal)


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
