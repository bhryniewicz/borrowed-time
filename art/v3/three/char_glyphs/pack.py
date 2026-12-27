#!/usr/bin/env python3
"""Przemalowanie brył z render.mjs na znaki kamieni wyboru postaci (28.12.2026, ROBOCZE): komputer Pracownika i znak
zapytania zablokowanej postaci. Technika i kolory pozostałych znaków (gen_char_stone_glyphs_klasy.py, wzorzec
art/v3/src/char_glyphs_dokladne_wzorzec.png): kość i stal w ciepłych beżach w skokowych tonach, ciemna kreska, światło
z lewej-góry, plamy krwi, ziarno; siatka 168 → 84 px.

Wyjście: assets/ui/char_select/glyph_{condemned,unknown}.png.
Użycie: python3 art/v3/three/char_glyphs/pack.py <katalog renderu> [katalog wyjścia]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageColor

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "art/v3"))
_args, sys.argv = sys.argv[1:], sys.argv[:1]  # moduł poniżej czyta własne argumenty
import gen_char_stone_glyphs_klasy as K  # noqa: E402

RAW = Path(_args[0])
OUT = Path(_args[1]) if len(_args) > 1 else ROOT / "assets/ui/char_select"
N = K.GRID
SWIATLO = np.array([-0.56, 0.66, 0.50])
RAMPA = [K.GLEB, K.CIEMNY, K.CIEN, K.SRODEK, K.JASNY, K.BLIK]
# znak zapytania zablokowanej postaci: te same beże przygaszone jak stary metal w cieniu – ma ustępować pozostałym
RAMPA_CIEMNA = ["#1f1d23", "#312d32", "#484040", "#61574f", "#807467", "#a89a88"]
SZKLO = ["#262a2b", "#30383a", "#3d4745"]
# część → (rampa, przesunięcie tonu)
MATERIALY = {
    "computer": {1: (RAMPA, 0.0), 2: (RAMPA, -0.16), 3: ([K.GLEB, K.GLEB, K.CIEMNY], 0.0), 4: (SZKLO, 0.0),
                 5: ([K.GAZ[2], K.GAZ[3]], 0.2), 6: ([K.KREW, K.KREW_BLIK], 0.0), 7: (RAMPA, 0.06)},
    "question": {1: (RAMPA_CIEMNA, 0.06), 2: (RAMPA_CIEMNA, 0.04), 3: (["#17161a", "#1f1d23"], 0.0), 4: (RAMPA_CIEMNA, 0.16)},
}
# plamy krwi: (środek x, y, promień x, y) w px znaku
KREW = {"computer": [(66, 24, 5, 6), (38, 78, 6, 3)], "question": [(54, 30, 4, 6), (45, 70, 4, 3)]}
KREW_TON = {"computer": (K.KREW, K.KREW_BLIK), "question": ("#501417", "#711c1d")}

# rysy: x0, y0, x1, y1 w px znaku
RYSY = {"computer": [(47, 50, 51, 48)],
        "question": [(31, 20, 33, 23), (44, 14, 46, 17), (55, 22, 53, 24), (47, 38, 45, 40)]}


def mapa(kind: str, co: str) -> np.ndarray:
    a = np.asarray(Image.open(RAW / f"{kind}_{co}_000.png").convert("RGBA"))
    k = a.shape[0] // N
    return a[k // 2::k, k // 2::k]


def otok(m: np.ndarray) -> np.ndarray:
    p = np.pad(m, 1)
    return (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m


def maluj(kind: str, seed: int) -> Image.Image:
    ident, nrm = mapa(kind, "id"), mapa(kind, "nrm")
    czesc, glab = ident[..., 0].astype(int), ident[..., 1].astype(int)
    maska = ident[..., 3] > 127
    czesc[~maska] = 0
    n = nrm[..., :3] / 127.5 - 1.0
    rng = np.random.default_rng(seed)
    jasnosc = n @ SWIATLO + K.szum(rng, N, 26) * 0.07 + K.szum(rng, N, 60) * 0.05
    if kind == "question":  # płaskie lico gaśnie od lewej-góry ku prawemu-dołowi
        gy, gx = np.mgrid[0:N, 0:N] / N - 0.5
        jasnosc = jasnosc - (gy * 0.45 + gx * 0.5)
    obraz = np.zeros((N, N, 4), np.uint8)
    for nr, (rampa, przes) in MATERIALY[kind].items():
        ton = np.clip(((jasnosc + przes + 0.30) / 1.22 * len(rampa)).astype(int), 0, len(rampa) - 1)
        for t, kol in enumerate(rampa):
            obraz[(czesc == nr) & (ton == t)] = (*ImageColor.getrgb(kol), 255)
    # krew: poszarpane plamy z ciemniejszym brzegiem
    y, x = np.mgrid[0:N, 0:N] / 2.0
    metal = np.isin(czesc, (1, 2, 7))  # w znaku zapytania 3 to rowki
    for kx, ky, rx, ry in KREW[kind]:
        pole = 1.0 - np.hypot((x - kx) / rx, (y - ky) / ry) + K.szum(rng, N, 30) * 0.55
        obraz[metal & (pole > 0.32)] = (*ImageColor.getrgb(KREW_TON[kind][0]), 255)
        obraz[metal & (pole > 0.62) & (jasnosc > 0.62)] = (*ImageColor.getrgb(KREW_TON[kind][1]), 255)
    # rysy i wgniecenia
    for x0, y0, x1, y1 in RYSY[kind]:
        for t in np.linspace(0, 1, 40):
            py, px = round((y0 + (y1 - y0) * t) * 2), round((x0 + (x1 - x0) * t) * 2)
            if metal[py, px]:
                obraz[py, px] = (*ImageColor.getrgb(K.CIEMNY), 255)
    # kreska wewnątrz: granice części i uskoki głębokości (rysowana po stronie dalszej)
    kreska = np.zeros((N, N), bool)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        c2, g2 = np.roll(czesc, (dy, dx), (0, 1)), np.roll(glab, (dy, dx), (0, 1))
        inna = (c2 != czesc) & (c2 > 0) & (czesc > 0) & ~np.isin(c2, (4, 5)) & (czesc != 5)
        kreska |= maska & (c2 > 0) & (g2 > glab) & (inna | (g2 - glab > 7))
    obraz[kreska] = (*ImageColor.getrgb(K.LINE), 255)
    # obrys sylwetki: 2 px siatki
    for _ in range(2):
        o = otok(maska)
        obraz[o] = (*ImageColor.getrgb(K.LINE), 255)
        maska = maska | o
    c = K.Plotno()
    c.im = Image.fromarray(obraz).resize(c.im.size, Image.NEAREST)
    return c.gotowe(seed)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for kind, gid, seed in (("computer", "condemned", 5), ("question", "unknown", 9)):
        im = maluj(kind, seed)
        im.save(OUT / f"glyph_{gid}.png")
        print("glyph", gid, im.getbbox())


if __name__ == "__main__":
    main()
