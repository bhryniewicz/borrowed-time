"""Symbole automatu w grubym pikselu (3 px, płótno 84×84 = 28×28 komórek) i te same rysunki w liczniku zasobów
(autor 22.12.2026: „na automacie pikselowe, krew i duszek w liczniku z automatu”). Mapy znaków rysowane ręcznie:
legenda `ascii` z palette.json, tylko tokeny; obrys `void` 1 komórka dokładany automatycznie.
Użycie (z katalogu repo):
  python3 art/v3/gen_symbols_pixel.py --symbole     # art/v3/src/reel_symbols_proba_piksel3/sym_*.png (bez czaszki
                                                    #   i klepsydry – te po pixelize_palette.py są dobre;
                                                    #   czas = zegarek: art/v3/gen_watches.py --symbol, 24.12.2026)
      potem: python3 art/anim_v3/reels_symbole.py --src=art/v3/src/reel_symbols_proba_piksel3
  python3 art/v3/gen_symbols_pixel.py --male        # te same rysunki przerysowane na 12×12 komórek (dymki łupu, ceny)
                                                    #   + duża ikona części z licznika (icon_scrap)
  python3 art/v3/gen_symbols_pixel.py --zabojstwo   # icon_kill i icon_kill_s: czaszka z bębna automatu
  python3 art/v3/gen_symbols_pixel.py --licznik     # Krew, Dusze: licznik, ceny, `_none` + wpisy manifestu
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
    # korona z rundy 6 uproszczona (autor 22.12.2026): pięć zębów, gładka obręcz, jeden czerwony klejnot
    "crown": """
..........B
.........Bb
.........Ba
...B.....Ba
..Bba...Bba
..Baa...Baa
B.Baab.Bbaa
BbBaabbbaaa
BaBaaaaaaDr
.BaaaaaaDrR
.BaaaaaaDrr
.BaaaaaaaDr
.VVVVVVVVVV
.BBBBBBBBBB
.baaaaaaaaa
.baaaaaaaaa
.FbbbbbbbbF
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
    # 24.12.2026 (autor): bardziej po ukosie (oś 43° → 50°, ucho wyżej), krótszy o ok. 6%
    "key": """
..........BBBBb..
.........BBbbbFF.
........BB....bFf
........Bb.....Ff
........Bb.....Ff
........bB....FFf
........BbbbFFFf.
.......BbFFFfff..
.......BbFf......
......BbFf.......
.....BbFf........
..B..BbFf........
.Bb.BbFf.........
bbbBbFf..........
.FBbFf...........
B.bFf............
bBbf.............
.bF..............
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


# korona: górna krawędź jako łamana (kolumna, wiersz) – czubki i doliny; czubki z kulkami
CROWNS = {
    "A": (((0, 3), (5, 8), (10, 0), (15, 8), (20, 3)), ()),                                          # trzy zęby
    "B": (((0, 2), (2.5, 8), (5, 2), (7.5, 8), (10, 2), (12.5, 8), (15, 2), (17.5, 8), (20, 2)), ()),  # pięć równych
    "C": (((1, 5), (5.5, 9), (10, 3), (14.5, 9), (19, 5)), ((1, 5), (10, 3), (19, 5))),               # trzy z kulkami
}


def crown_cells(var: str) -> np.ndarray:
    """Stalowa korona z dużych płaszczyzn: gładki korpus z zębami, jasna gruba krawędź, gruba obręcz, klejnoty."""
    pts, balls = CROWNS[var]
    c = np.full((17, 21), ".")
    base = 11  # wiersz szczeliny między zębami a obręczą
    px, py = zip(*pts)
    top = np.round(np.interp(np.arange(21), px, py)).astype(int)
    for x in range(21):
        near = max(top[max(0, x - 1)], top[min(20, x + 1)])  # stromy stok: krawędź ciągła, bez dziur
        rim = min(base - 1, max(top[x] + 1, near))
        c[top[x]:base, x] = "a" if x < 14 else "A"
        c[top[x]:rim, x] = "B" if x <= 10 else "b"
        c[rim, x] = "b" if x <= 10 else "F"
    for cx, y in balls:
        x0 = min(max(cx - 1, 0), 18)
        c[y - 3:y, x0:x0 + 3] = np.array([list("BBb"), list("BbF"), list("bFf")])
    c[base] = "V"
    c[base + 1], c[base + 1, 14:] = "B", "b"
    c[base + 2:base + 5] = "a"
    c[base + 5], c[base + 5, 14:] = "F", "f"
    gem = np.array([list("VRrDV"), list("RRrrD"), list("RrrrD"), list("rrrDD"), list("VrDSV")])
    c[base + 1:base + 6, 8:13] = gem
    c[base + 1:base + 6, [7, 13]] = "V"
    for x in (2, 16):
        c[base + 2:base + 5, x:x + 3] = np.array([list("GGG"), list("GGg"), list("Ggg")])
    return c


INK_PULL = 1.0
SHEET = "art/v3/src/reel_symbols_wzorzec_zielen.png"


def survivor_soft(grid: int = 34) -> Image.Image:
    """Ocalony z dokładnego rysunku (arkusz wzorców), tylko lekko spikselizowany: komórka = najczęstszy materiał,
    linia tuszu waży INK_PULL razy więcej (inaczej kontury dłoni i kaptura rwą się w szum). Obrys `void` dokładany."""
    a = np.asarray(Image.open(SHEET).convert("RGB").crop((1950, 880, 2380, 1490))).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = a.mean(-1)
    bg = (r - g > 60) & (b - g > 60)
    green = ~bg & (g - r > 25) & (g - b > 5) & (lum > 70)
    ink = ~bg & ~green & (lum < 95)
    rest = ~(bg | green | ink)
    masks = {"grace": green, "bone": rest & (lum > 208), "bone-shade": rest & (lum <= 208) & (lum > 185),
             "flesh": rest & (lum <= 185), "void": ink}
    al = ~bg
    ys, xs = np.where(nd.binary_opening(al, np.ones((3, 3))))
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    k = (y1 - y0) / grid
    w = round((x1 - x0) / k)

    def cover(m: np.ndarray) -> np.ndarray:
        im = Image.fromarray((m * 255).astype(np.uint8)).crop((x0, y0, x1, y1))
        return np.asarray(im.resize((w, grid), Image.BOX)) / 255.0
    names = list(masks)
    cov = np.stack([cover(masks[n]) for n in names])
    cov[-1] *= INK_PULL
    pick = cov.argmax(0)
    out = np.zeros((grid + 2, w + 2, 4), np.uint8)
    vis = cover(al) >= 0.5
    cols = np.array([rgb(TOK[n]) + (255,) for n in names], np.uint8)
    out[1:-1, 1:-1][vis] = cols[pick[vis]]
    solid = (out[..., 3] > 0) & (out[..., :3] != VOID).any(-1)  # rysunek ma już swój kontur – bez podwajania
    out[nd.binary_dilation(solid, np.ones((3, 3))) & ~solid] = VOID + (255,)
    return Image.fromarray(out, "RGBA")


def art(name: str) -> Image.Image:
    """Rysunek z obrysem, 1 komórka = 1 px."""
    if name == "seal":
        c = seal_cells()
    elif name[:-1] == "crown":  # warianty z rundy 7 (nieużywane w grze)
        c = crown_cells(name[-1])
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


# Przesunięcie rysunku na płótnie (px): nieparzysta liczba komórek nie ma środka w siatce 3 px (rysunek stał 1,5 px
# w lewo), a kamienny kafel leży ok. 0,5 px na prawo od środka pola (24.12.2026, autor: pieczęć na środku kamienia).
NUDGE = {"key": (2, -1), "seal": (2, 1), "survivor": (2, 0)}


def symbols() -> None:
    """`--symbole` – wszystkie; `--symbole=key,seal` – tylko wskazane."""
    only = [a.split("=")[1].split(",") for a in sys.argv if a.startswith("--symbole=")]
    for s in only[0] if only else ("blood", "soul", "key", "seal", "crown", "survivor"):
        im = place(survivor_soft(), 42, 42, 2) if s == "survivor" else place(art(s), 28, 28, 3)
        out = Image.new("RGBA", im.size, (0, 0, 0, 0))
        out.paste(im, NUDGE.get(s, (0, 0)))
        out.save(OUT / f"sym_{s}.png")


# plik w grze: (rysunek, płótno w komórkach, piksel pliku, wariant `_none`)
SRC = "art/v3/gen_symbols_pixel.py --licznik (22.12.2026, ten sam rysunek co symbol automatu)"
FILES = {
    CUR + "cur-blood.png": ("blood", (22, 20), 3, False),
    CUR + "cur-soul.png": ("soul", (22, 20), 3, False),
    CUR + "cur-slots.png": ("anvil", (22, 20), 3, False),
    CELLAR + "icon_blood.png": ("blood", (16, 20), 4, False),
    CELLAR + "icon_soul.png": ("soul", (16, 21), 3, False),
    RES + "bloodNone.png": ("blood", (16, 20), 4, True),
    RES + "soulNone.png": ("soul", (16, 21), 3, True),
}
SIZES = {"icon_soul.png": (64, 64), "soulNone.png": (64, 64)}  # rozmiar pliku bez zmian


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


# Małe kadry (dymek łupu, ceny; poniżej 40 px): duży rysunek nie mieści się w całkowitej skali, więc jest osobny,
# 10×10 + obrys. Wpisy `icon_*_s` w manifeście (skala 2), wybiera je UiAssets po polu `small` dużej ikony.
SMALL = {
    "blood": """
...D....
...rD...
..DrrD..
..RrrD..
.DrrrrD.
.RrrrrD.
DRrrrrrD
DrRrrrDD
.DrrrDS.
..DDDS..
""",
    "soul": """
...gGGg...
..gGGGGg..
..GVGVGg..
..GVGVGg..
.gGGGGGGg.
gGGGVGGGGg
g.gGGGGg.g
..gGGGGg..
...gGGGGg.
......gGg.
""",
    "anvil": """
.Bba....rr
.baaArrrrD
.baaADDD..
..........
BBBBBBBBBB
bbbaaaaaaA
.faaaaaaA.
...baaA...
..bbaaaA..
.bbaaaaaA.
""",
    # skrzyżowana śruba i kolec – ten sam motyw co licznik części w prawym panelu (cur-slots.png, three/pixelize.py)
    "parts": """
.bb....BB.
BbaA..Bbba
baaA.BbaA.
.AAaVbaA..
...aBbA...
...BbaA...
..rbAVaa..
.RrD.aBba.
RrD..abaA.
rD....AA..
""",
}
SMALL_FILES = {CELLAR + "icon_blood_s.png": ("blood", False), CELLAR + "icon_soul_s.png": ("soul", False),
               CELLAR + "icon_scrap_s.png": ("parts", False), RES + "bloodNone_s.png": ("blood", True),
               RES + "soulNone_s.png": ("soul", True)}


def small() -> None:
    for f, (name, none) in SMALL_FILES.items():
        FULL["_"] = SMALL[name]
        im = place(art("_"), 12, 12, 1)
        if none:
            im = strike(remap(im, GREY | {"scab-dark": "wall-seam"}), 0)
            p = im.load()
            for i in range(12):  # kreska z obrysem po obu stronach
                for d in (-1, 1):
                    if 0 <= 11 - i + d < 12:
                        p[i, 11 - i + d] = VOID + (255,)
        im.save(f)
    # duża ikona części = rysunek z licznika (22×20 komórek), rozmiar pliku bez zmian
    im = Image.open(CUR + "cur-slots.png").convert("RGBA").resize((22, 20), Image.NEAREST)
    place(im, 28, 22, 5).crop((-2, -1, 142, 111)).save(CELLAR + "icon_scrap.png")


# Zabójstwo (dymek łupu, raport): czaszka z bębna automatu (autor 24.12.2026; poprzednia, pęknięta z krwią, odrzucona).
# Duża = symbol 1:1 (komórki 2 px) na płótnie 46×50, czyli w kadrze raportu bez skalowania; mała przerysowana ręcznie.
KILL_SMALL = """
..bBBBb..
.BBBBBBb.
BBBBBBBbF
BBBBBBbbF
bVVBBbVVF
FVVbVbVVF
.FbBVBbF.
..bBBBb..
..FVFVF..
..FbbbF..
"""


def kill() -> None:
    im = Image.open(OUT / "sym_skull.png").convert("RGBA")
    im = Image.fromarray(np.where(np.array(im)[..., 3:] < 128, 0, np.array(im)).astype(np.uint8), "RGBA")
    im = im.crop(im.getbbox())
    im = im.resize((im.width // 3, im.height // 3), Image.NEAREST)  # komórka symbolu = 3 px
    place(im, 23, 25, 2).save(RES + "killSkull.png")
    FULL["_"] = KILL_SMALL
    place(art("_"), 12, 12, 1).save(CELLAR + "icon_kill_s.png")


if __name__ == "__main__":
    if "--zabojstwo" in sys.argv:
        kill()
    if "--male" in sys.argv:
        small()
    if any(a.startswith("--symbole") for a in sys.argv):
        symbols()
    if "--licznik" in sys.argv:
        counter()
