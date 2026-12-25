"""Monety – waluta gry od 25.12.2026 (decyzja autora: „Krew zmieniamy na monety”, stare pliki Krwi zostają).
Ten sam przepis co kropla i duszek (`gen_symbols_pixel.py`): mapy komórek, obrys `void` 1 komórka, światło
z lewej-góry, tylko tokeny – złoto `gold` / `gold-dark`, blik `bone-shade`, wybity znak firmy: czaszka z rogami.
Użycie (z katalogu repo): python3 art/v3/gen_coin_icons.py   # PNG + wpisy manifestu; potem godot --headless --import
Skórkę waluty wybiera `ui.blood_skin` w data/balance.json (scripts/ui/currency_skin.gd)."""
import json
from pathlib import Path

import numpy as np
from PIL import Image

import gen_symbols_pixel as P
from gen_resource_icons import CELLAR, CUR, GREY, RES, VOID, remap, strike

P.KEYS |= {"O": "gold", "o": "gold-dark"}
SRC = "art/v3/gen_coin_icons.py (25.12.2026)"
DRUM = "assets/ui/reels/drum/"
REELS = "assets/ui/reels/"
SCRAP = {"gold": "ash-light", "gold-dark": "panel"}  # `_none`: szarość

MARK = """
V.......V
V.......V
VV.....VV
.VVVVVVV.
.VVVVVVV.
.V..V..V.
.V..V..V.
.VVVVVVV.
..VVVVV..
..V.V.V..
"""
SMALL = """
...bbOO...
.bbOOOOOo.
.bVOOOOVo.
bOVOOOOVOo
bOVVVVVVOo
OOVOVVOVOo
OOVVVVVVOo
.OOVOOVOo.
.oOOOOOoo.
...oooo...
"""


def cells(s: str) -> np.ndarray:
    return np.array([list(r) for r in s.strip("\n").split("\n")])


def stamp(c: np.ndarray, part: np.ndarray, x: int, y: int) -> None:
    v = c[y:y + part.shape[0], x:x + part.shape[1]]
    v[part != "."] = part[part != "."]


def coin(n: int = 17, mark: bool = True) -> np.ndarray:
    """Moneta na wprost: wypukły rant, rowek w cieniu, gładkie lico, znak."""
    y, x = np.mgrid[0:n, 0:n] - (n - 1) / 2.0
    r = np.hypot(x, y)
    lit = -(x + y) / np.maximum(r, 1)
    out = (n - 1) / 2.0 + 0.35
    c = np.full((n, n), ".")
    c[r <= out] = "O"
    rim = (r <= out) & (r > out - 1.25)
    c[rim & (lit > 0.75)] = "b"
    c[rim & (lit < -0.35)] = "o"
    groove = (r <= out - 1.25) & (r > out - 2.25)
    c[groove & (lit > 0.5)] = "o"
    if mark:
        m = cells(MARK)
        stamp(c, m, (n - m.shape[1]) // 2, (n - m.shape[0]) // 2)
    return c


def lying(w: int, h: int) -> np.ndarray:
    """Moneta na płask: wierzch `gold` z blikiem, rant 1–2 komórki w cieniu."""
    c = np.full((h, w), ".")
    top = h - 2
    for y in range(h):
        cut = {0: 2, 1: 1}.get(min(y, h - 1 - y), 0)
        c[y, cut:w - cut] = "O" if y < top else "o"
    c[0, 2:w // 2 + 1] = "b"
    c[1, 1] = "b"
    c[top, 0] = c[top, 1] = "O"
    c[top + 1, 0:1] = "."
    return c


def ring(c: np.ndarray, part: np.ndarray, x: int, y: int) -> None:
    """Część z obrysem `void` na wierzchu tego, co już leży."""
    p = np.pad(part, 1, constant_values=".")
    solid = p != "."
    halo = P.nd.binary_dilation(solid, np.ones((3, 3))) & ~solid
    big = np.pad(c, 1, constant_values=".")
    v = big[y:y + p.shape[0], x:x + p.shape[1]]
    v[halo & (v != ".")] = "V"
    v[solid] = p[solid]
    c[:] = big[1:-1, 1:-1]


def purse() -> np.ndarray:
    """Licznik: moneta ze znakiem, za nią druga. 23 komórki × 2 px = 46 px, czyli dokładnie ICON_H licznika."""
    c = np.full((21, 22), ".")
    ring(c, coin(17, False), 5, 0)
    ring(c, coin(17), 0, 4)
    return c


def heap() -> np.ndarray:
    """Pole wielkiego bębna bonusu: kopiec monet, na wierzchu jedna duża ze znakiem."""
    c = np.full((29, 41), ".")
    rows = [(25, (0, 10, 20, 30)), (21, (4, 15, 26)), (17, (7, 23)), (13, (9, 21))]
    for y, xs in reversed(rows):
        for x in xs:
            ring(c, lying(11, 4), x, y)
    ring(c, coin(19, False), 11, 0)
    stamp(c, cells(MARK), 16, 4)
    return c


def picture(c: np.ndarray) -> Image.Image:
    P.FULL["_"] = "\n".join("".join(r) for r in c)
    return P.art("_")


def big(im: Image.Image, cw: int, ch: int, px: int, name: str) -> None:
    P.place(im, cw, ch, px).save(name)


def none(im: Image.Image, up: int) -> Image.Image:
    return strike(remap(im, GREY | SCRAP), up)


def main() -> None:
    one, pile = picture(coin()), picture(purse())
    big(one, 28, 28, 3, REELS + "sym_coin.png")
    big(pile, 33, 30, 2, CUR + "cur-coin.png")
    big(one, 20, 20, 4, CELLAR + "icon_coin.png")
    big(none(P.place(one, 20, 20, 1), 1), 20, 20, 4, RES + "coinNone.png")
    sm = P.place(picture(cells(SMALL)), 12, 12, 1)
    sm.save(CELLAR + "icon_coin_s.png")
    off = none(sm.copy(), 0)
    p = off.load()
    for i in range(12):
        for d in (-1, 1):
            if 0 <= 11 - i + d < 12:
                p[i, 11 - i + d] = VOID + (255,)
    off.save(RES + "coinNone_s.png")
    big(picture(heap()), 43, 31, 3, DRUM + "sym_big_coin.png")
    manifest()


# nowy wpis: (id, wzór – wpis Krwi, plik, pola zmienione)
ENTRIES = [
    ("icon_coin", "icon_blood", CELLAR + "icon_coin.png",
     {"size": [80, 80], "display_scale": 0.3, "small": "icon_coin_s", "_old_size": [8, 8]}),
    ("icon_coin_s", "icon_blood_s", CELLAR + "icon_coin_s.png", {}),
    ("icon_coin_none", "icon_blood_none", RES + "coinNone.png",
     {"size": [80, 80], "display_scale": 0.3, "small": "icon_coin_none_s", "_old_size": [8, 8]}),
    ("icon_coin_none_s", "icon_blood_none_s", RES + "coinNone_s.png", {}),
    ("side_cur_v6_coin", "side_cur_v6_blood", CUR + "cur-coin.png", {}),
    ("reel_sym_coin", "reel_sym_blood", REELS + "sym_coin.png", {"accent": "gold"}),
    ("reel_drum_big_coin", "reel_drum_big_blood", DRUM + "sym_big_coin.png", {"accent": "gold"}),
]
NOTE = "waluta `blood` w skórce monet (ui.blood_skin = coins, CurrencySkin); odpowiednik wpisu {0}, który zostaje"


def manifest() -> None:
    man = Path("data/assets.json")
    s = man.read_text()
    for id_, ref, f, over in ENTRIES:
        a = s.index(f'"id": "{ref}"')
        a, b = s.rindex("{", 0, a), s.index("\n    }", a) + 6
        e = json.loads(s[a:b]) | {"id": id_, "file": f, "source": SRC, "note": NOTE.format(ref)} | over
        txt = json.dumps(e, ensure_ascii=False, indent=2).replace("\n", "\n    ")
        if f'"id": "{id_}"' in s:
            i = s.index(f'"id": "{id_}"')
            i, j = s.rindex("{", 0, i), s.index("\n    }", i) + 6
            s = s[:i] + txt + s[j:]
        else:
            s = s[:b] + ",\n    " + txt + s[b:]
    json.loads(s)
    man.write_text(s)


if __name__ == "__main__":
    main()
