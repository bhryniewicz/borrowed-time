"""Symbole automatu w grubym pikselu (3 px, płótno 84×84 = 28×28 komórek) i te same rysunki w liczniku zasobów
(autor 22.12.2026: „na automacie pikselowe, krew i duszek w liczniku z automatu”). Mapy znaków rysowane ręcznie:
legenda `ascii` z palette.json, tylko tokeny; obrys `void` 1 komórka dokładany automatycznie.
Użycie (z katalogu repo):
  python3 art/v3/gen_symbols_pixel.py --symbole     # art/v3/src/reel_symbols_proba_piksel3/sym_*.png (bez czaszki
                                                    #   i klepsydry – te po pixelize_palette.py są dobre)
      potem: python3 art/anim_v3/reels_symbole.py --src=art/v3/src/reel_symbols_proba_piksel3
  python3 art/v3/gen_symbols_pixel.py --licznik     # Krew, Dusze, Złom: licznik, ceny, `_none` + wpisy manifestu
na końcu: godot --headless --import"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

from gen_resource_icons import CELLAR, CUR, GREY, RES, TOK, VOID, remap, rgb, strike

OUT = Path("art/v3/src/reel_symbols_proba_piksel3")
KEYS = {"V": "void", "A": "panel", "a": "ash-light", "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark",
        "R": "alarm", "r": "blood", "D": "scab", "S": "scab-dark", "G": "grace", "g": "grace-dark", "W": "wall-seam",
        "X": "void-deep"}
# prawa połowa odbitych map: o ton ciemniej (światło z lewej)
SHADE = str.maketrans("BbFaGrR", "bFfAgDr")

HALF = {  # lewa połowa ze środkową kolumną
    "crown": """
..........B
.........Bb
.........Bb
...B.....Ba
..Bb....Bba
..BaA...Baa
B.BaA..Bbaa
BbBaAA.Baab
BabaAABbaDr
.BaaaABaDrR
.BaaaabaDrr
.BaaaaaaaDr
.VVVVVVVVVV
.BBBBBBBBBB
.baGGGaaaaa
.baGggaaaaa
.FbbbbbbbbF
..aaaaaaaaa
""",
    "survivor": """
.....GGGG
...GGgggg
..Ggggbbb
.GgggbBBB
.GggbBBBB
.GggbBVVV
.GggBVVff
.GggbVfff
..GgbVVff
..GGbbVVV
...bBbbVV
..bBBbVFf
..BBbbVFf
.bBBbbVFf
.BBbbVFFf
.BbbVbBBf
.bFVbbbBf
.FVbBBbFF
..bBBbbFf
.bBBbbbFb
bBBbbbbFb
FFFFFfFFf
""",
}
FULL = {
    "blood": """
.....D.....
....SrS....
....DrD....
...DrrrD...
...rrrrr...
..DRrrrrD..
..rRrrrrr..
.DRrrrrrrD.
.rRrrrrrrr.
DRRrrrrrrDS
DRRrrrrrrDD
DrrrrrrrrDS
SrrrrrrrDDS
.DrrrrrDDD.
.SDrrDDDSS.
...SSSSS...
""",
    "soul": """
.....gg.......
....gGGGGg....
...gGGGGGGg...
...gVVGVVGg...
...GVVGVVGG...
...GGggGgGg...
...GGVVGGGg...
..gGGVVGGGGg..
.gGGGGGGGGGGg.
gGGgGGGGGGGGGg
gg.gGGGGGgg.Gg
...gGGGGGg....
....GGGGGg....
....gGGGGGg...
.....gGGGGGg..
.......gGGGg..
..........Gg..
..........g...
""",
    "key": """
............bBBBb...
...........BB.bbbF..
..........BB....bFf.
..........Bb.....Ff.
..........Bb.....Ff.
..........bB....bFf.
..........bbBb.bFff.
.........BbFbFFFff..
........BbFf.fff....
.......BbFf.........
......BbFf..........
..B..BbFf...........
.Bb.BbFf............
bbbBbFf.............
.FBbFf..............
B.bFf...............
bBbf................
.bF.................
""",
    # kowadło z młotem (Złom)
    "anvil": """
..BBBBb.............
..Baaaa.........rr..
..baaaA......rrrrD..
..baaaA..rrrrrDDD...
..baaaArrrrDDD......
..baaaADDDD.........
..faaAA.............
VVVVVVVVVVVVVVVVVVVV
VVVBBBBBBBBBBBBBBBBB
bBBbbbbbbbbbbbbbbbbF
FbbbFaaaaaaaaaaaaaAA
.fFFfaaaaaaaaaaaAAA.
...ffaaaaaaaaaAAA...
.......baaaaA.......
......bbaaaaAA......
....bbbbbbbbbbbF....
...FaaaaaaaaaaaAA...
...FaaaaVVVVaaaAA...
""",
}


def rows(name: str) -> list:
    if name in FULL:
        return FULL[name].strip("\n").split("\n")
    return [r + r[-2::-1].translate(SHADE) for r in HALF[name].strip("\n").split("\n")]


def seal_cells() -> np.ndarray:
    """Pieczęć: falisty krążek laku, rowek i wypukły krzyż (światło z lewej-góry)."""
    n = 21
    y, x = np.mgrid[0:n, 0:n] - (n - 1) / 2.0
    r, t = np.hypot(x, y), np.arctan2(y, x)
    c = np.full((n, n), ".")
    lit = -(x + y) / np.maximum(r, 1)
    disc = r < 9.7 + 0.55 * np.cos(8 * t)
    c[disc] = "r"
    c[disc & (lit < -0.75)] = "D"
    c[disc & (lit > 1.05) & (r > 8.2)] = "R"
    c[(r < 7.4)] = "D"
    c[(r < 7.4) & (r > 6.4) & (lit > 0.4)] = "S"
    cross = ((abs(x) <= 1) & (abs(y) <= 5)) | ((abs(y + 1) <= 1) & (abs(x) <= 4))
    c[np.roll(np.roll(cross, 1, 0), 1, 1) & (r < 7.4)] = "S"
    c[cross] = "r"
    c[(x == -1) & (abs(y) <= 5)] = "R"
    c[(y == -2) & (abs(x) <= 4) & (x < 1)] = "R"
    return c


def art(name: str) -> Image.Image:
    """Rysunek z obrysem, 1 komórka = 1 px."""
    if name == "seal":
        c = seal_cells()
    else:
        rr = rows(name)
        assert len({len(r) for r in rr}) == 1, (name, [len(r) for r in rr])
        c = np.array([list(r) for r in rr])
    c = np.pad(c, 1, constant_values=".")
    a = c != "."
    out = np.zeros(c.shape + (4,), np.uint8)
    out[nd.binary_dilation(a, np.ones((3, 3)))] = VOID + (255,)
    for k, tok in KEYS.items():
        out[c == k] = rgb(TOK[tok]) + (255,)
    return Image.fromarray(out, "RGBA")


def place(im: Image.Image, w: int, h: int, px: int) -> Image.Image:
    assert im.width <= w and im.height <= h, (im.size, w, h)
    cv = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cv.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
    return cv.resize((w * px, h * px), Image.NEAREST)


def symbols() -> None:
    for s in ("blood", "soul", "key", "seal", "crown", "survivor"):
        place(art(s), 28, 28, 3).save(OUT / f"sym_{s}.png")


# plik w grze: (rysunek, płótno w komórkach, piksel pliku, wariant `_none`)
SRC = "art/v3/gen_symbols_pixel.py --licznik (22.12.2026, ten sam rysunek co symbol automatu)"
FILES = {
    CUR + "cur-blood.png": ("blood", (22, 20), 3, False),
    CUR + "cur-soul.png": ("soul", (22, 20), 3, False),
    CUR + "cur-slots.png": ("anvil", (22, 20), 3, False),
    CELLAR + "icon_blood.png": ("blood", (16, 20), 4, False),
    CELLAR + "icon_soul.png": ("soul", (16, 21), 3, False),
    CELLAR + "icon_scrap.png": ("anvil", (28, 22), 5, False),
    RES + "bloodNone.png": ("blood", (16, 20), 4, True),
    RES + "soulNone.png": ("soul", (16, 21), 3, True),
}
SIZES = {"icon_soul.png": (64, 64), "soulNone.png": (64, 64), "icon_scrap.png": (144, 112)}  # rozmiar pliku bez zmian


def counter() -> None:
    man = Path("data/assets.json")
    s = man.read_text()
    for f, (name, cells, px, none) in FILES.items():
        im = place(art(name), *cells, 1)
        if none:
            im = strike(remap(im, GREY | {"scab-dark": "wall-seam"}), 1)
        im = im.resize((im.width * px, im.height * px), Image.NEAREST)
        w, h = SIZES.get(Path(f).name, im.size)
        cv = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        cv.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
        cv.save(f)
        a = s.index(f'"file": "{f}"')
        a, b = s.rindex("{", 0, a), s.index("\n    }", a)
        e = re.sub(r'"source": "[^"]*"', f'"source": "{SRC}"', s[a:b], count=1)
        e = re.sub(r'("size": \[\s*)\d+(,\s*)\d+', rf"\g<1>{w}\g<2>{h}", e, count=1)
        if f.startswith(CUR):
            e = re.sub(r"44×48 komórek, 1:1 na ekranie", "22×20 komórek po 3 px, 1:1 jak symbole bębna", e)
        s = s[:a] + e + s[b:]
    man.write_text(s)


if __name__ == "__main__":
    if "--symbole" in sys.argv:
        symbols()
    if "--licznik" in sys.argv:
        counter()
