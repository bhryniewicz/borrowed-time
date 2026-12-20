#!/usr/bin/env python3
"""Sztandar nazwy ekranu (lewy górny róg każdego ekranu; prośba autora 20.12.2026).

Pixel art UI (Nearest, gra rysuje ×3), ŚCIŚLE tokeny palety (assets/palette/tokens.json), alfa 0/255, obrys 1 px
`void`. Barwy jak sztandary z krzyżem na panelu bocznym / w piwnicy: tkanina scab z fałdami scab-dark/scab-deep,
grzbiety fałd blood, haftowana lamówka blood przy brzegach, postrzępiony jaskółczy ogon na końcu. Żelazny drzewiec
(rampa iron) wychodzi z okucia przy lewej krawędzi ekranu i kończy się grotem.

Części (ScreenBanner składa je w grze; wysokość wspólna 32 px grafiki):
* mount.png  10×32 – okucie przy krawędzi ekranu (płyta z nitami) + początek drzewca;
* rod.png     8×32 – kafel drzewca (powtarzany nad tkaniną);
* finial.png 12×32 – koniec drzewca z gałką i grotem;
* mid.png    24×32 – kafel tkaniny pod napis (powtarzalny w poziomie);
* tail.png   28×32 – postrzępiony jaskółczy ogon (wiewa: gra przesuwa paski kolumn w pionie).
Wyjście: assets/ui/banner/*.png + podgląd art/previews/screen_banner.png (×3, z kaflami).
Użycie: python3 art/v3/gen_screen_banner.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/banner"
PREVIEW = ROOT / "art/previews/screen_banner.png"
H = 32
ROD_Y0, ROD_Y1 = 2, 7  # drzewiec (z obrysem) w wierszach 2..7
CL_Y0, CL_Y1 = 5, 30  # tkanina (z obrysem) w wierszach 5..30

TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
       if t["value"].startswith("#") and len(t["value"]) == 7}


def rgb(name: str) -> tuple:
    v = TOK[name].lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def canvas(w: int) -> list:
    return [[None] * w for _ in range(H)]


def save(px: list, name: str) -> Image.Image:
    w = len(px[0])
    im = Image.new("RGBA", (w, H), (0, 0, 0, 0))
    for y in range(H):
        for x in range(w):
            if px[y][x]:
                im.putpixel((x, y), rgb(px[y][x]))
    OUT.mkdir(parents=True, exist_ok=True)
    im.save(OUT / name)
    return im


# fałdy tkaniny: walor kolumny w kaflu (0 najciemniej .. 4 grzbiet); szerokie, miękkie pasy jak sztandary panelu
FOLD = [3, 3, 3, 3, 3, 2, 2, 1, 1, 0, 0, 0, 1, 1, 2, 2, 3, 3, 3, 2, 2, 1, 1, 2]


def cloth_color(x: int, y: int, fold_x: int) -> str:
    v = FOLD[fold_x % len(FOLD)]
    if y <= CL_Y0 + 3:  # cień drzewca na górze tkaniny
        v = max(0, v - 1)
    if y >= CL_Y1 - 1:  # podwinięty dół
        v = max(0, v - 1)
    if v == 2:  # przejście scab-dark / scab – szachownica
        return "scab" if (x + y) % 2 else "scab-dark"
    return {0: "scab-deep", 1: "scab-dark", 3: "scab", 4: "blood"}[v]


def trim_rows() -> tuple:
    return (CL_Y0 + 4, CL_Y1 - 3)


def gen_mid() -> list:
    w = len(FOLD)
    px = canvas(w)
    t0, t1 = trim_rows()
    for y in range(CL_Y0, CL_Y1 + 1):
        for x in range(w):
            if y in (CL_Y0, CL_Y1):
                px[y][x] = "void"
            elif y in (t0, t1):
                px[y][x] = "blood"  # haftowana lamówka
            else:
                px[y][x] = cloth_color(x, y, x)
    return px


def gen_tail() -> list:
    w = 28
    px = canvas(w)
    t0, t1 = trim_rows()
    mid_y = (CL_Y0 + CL_Y1) / 2
    apex = 13  # wierzchołek wcięcia jaskółczego ogona
    rng = np.random.default_rng(7)
    for x in range(w):
        # górny brzeg opada lekko ku końcowi, dolny się podnosi (zwężenie ogona)
        top = CL_Y0
        bot = CL_Y1
        # wcięcie V od prawej
        notch = 0.0 if x < apex else (x - apex) / (w - 1 - apex) * ((bot - top) / 2 - 1)
        for y in range(top, bot + 1):
            if abs(y - mid_y) < notch + 0.01:
                continue
            px[y][x] = "C"
    # postrzępienie: wycięcia przy końcach płatów
    for x in range(w - 7, w):
        for y in range(H):
            if px[y][x] == "C" and rng.random() < (x - (w - 8)) / 11:
                px[y][x] = None
    for x in range(apex, apex + 4):  # nitki w wierzchołku wcięcia
        y = int(mid_y + (0.5 if x % 2 else -0.5))
        if px[y][x] == "C" and rng.random() < 0.4:
            px[y][x] = None
    # dolny płat = lustro górnego z przesunięciem strzępów o 1 kolumnę (nie idealnie symetrycznie)
    for y in range(int(mid_y) + 1, CL_Y1 + 1):
        src = CL_Y0 + CL_Y1 - y
        for x in range(w):
            sx = min(w - 1, x + 1) if x >= w - 8 else x
            px[y][x] = px[src][sx]
    # kolor + obrys
    mask = np.array([[c == "C" for c in row] for row in px])
    for y in range(H):
        for x in range(w):
            if not mask[y, x]:
                continue
            edge = any(not (0 <= y + dy < H and 0 <= x + dx < w and mask[y + dy, x + dx])
                       for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)) if not (x + dx < 0))
            if edge:
                px[y][x] = "void"
            else:
                # lamówka podąża za brzegiem (2 px od krawędzi górnej/dolnej płata)
                if y in (t0, t1) and x < apex - 1:
                    px[y][x] = "blood"
                else:
                    px[y][x] = cloth_color(x, y, x)
    return px


IRON = ["iron-shadow", "void-2", "panel", "ash-light", "flesh-dark"]


def rod_col(px: list, x: int) -> None:
    px[ROD_Y0][x] = "void"
    px[ROD_Y0 + 1][x] = "flesh-dark" if x % 5 == 1 else "ash-light"
    px[ROD_Y0 + 2][x] = "panel"
    px[ROD_Y0 + 3][x] = "void-2"
    px[ROD_Y0 + 4][x] = "iron-shadow"
    px[ROD_Y1][x] = "void"


def gen_rod() -> list:
    w = 8
    px = canvas(w)
    for x in range(w):
        rod_col(px, x)
    return px


def gen_mount() -> list:
    w = 10
    px = canvas(w)
    for x in range(w):
        rod_col(px, x)
    # płyta okucia przy krawędzi ekranu: x 0..6, y 0..13
    for y in range(0, 14):
        for x in range(0, 7):
            if y in (0, 13) or x == 6:
                px[y][x] = "void"
            elif x == 0 or y == 1:
                px[y][x] = "ash-light" if y == 1 else "panel"
            elif x == 5 or y == 12:
                px[y][x] = "iron-shadow"
            else:
                px[y][x] = "void-2" if (x + y) % 3 else "panel"
    for (rx, ry) in ((2, 3), (2, 10)):  # nity
        px[ry][rx] = "bone-shade"
        px[ry + 1][rx + 1] = "iron-shadow"
    # obejma drzewca przy płycie
    for y in range(ROD_Y0 - 1, ROD_Y1 + 2):
        px[y][7] = "void"
        px[y][8] = "flesh-dark" if y < 4 else "panel"
        px[y][9] = "void"
    return px


def gen_finial() -> list:
    w = 12
    px = canvas(w)
    for x in range(0, 3):
        rod_col(px, x)
    # gałka
    for y in range(ROD_Y0 - 1, ROD_Y1 + 2):
        for x in range(3, 6):
            edge = y in (ROD_Y0 - 1, ROD_Y1 + 1) or x == 5 or x == 3
            px[y][x] = "void" if edge else ("ash-light" if y < 4 else "void-2")
    # grot
    cy = (ROD_Y0 + ROD_Y1) / 2
    for x in range(6, w):
        half = (w - 1 - x) * 0.45 + 0.5
        for y in range(H):
            if abs(y + 0.5 - (cy + 0.5)) <= half:
                px[y][x] = "panel" if y < cy else "iron-shadow"
    for y in range(H):  # obrys grotu
        for x in range(6, w):
            if px[y][x] and px[y][x] != "void":
                nb = [(y + dy, x + dx) for dy, dx in ((1, 0), (-1, 0), (0, 1))]
                if any(not (0 <= a < H and 0 <= b < w) or px[a][b] is None for a, b in nb):
                    px[y][x] = "void"
    px[int(cy)][7] = "bone-shade"
    return px


def main() -> None:
    parts = {
        "mount.png": gen_mount(), "rod.png": gen_rod(), "finial.png": gen_finial(),
        "mid.png": gen_mid(), "tail.png": gen_tail(),
    }
    ims = {k: save(v, k) for k, v in parts.items()}
    # podgląd: okucie + 6 kafli tkaniny z drzewcem + ogon + grot
    n = 5
    W = 10 + 24 * n + 28 + 4
    pv = Image.new("RGBA", (W, H), rgb("void-2"))
    x = 10
    for _ in range(n):
        pv.alpha_composite(ims["mid.png"], (x, 0))
        x += 24
    pv.alpha_composite(ims["tail.png"], (x, 0))
    for rx in range(10, x + 2, 8):
        pv.alpha_composite(ims["rod.png"], (rx, 0))
    pv.alpha_composite(ims["finial.png"], (x + 2, 0))
    pv.alpha_composite(ims["mount.png"], (0, 0))
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    pv.resize((W * 4, H * 4), Image.NEAREST).save(PREVIEW)
    print("ok:", ", ".join(f"{k} {im.size}" for k, im in ims.items()), "→", PREVIEW)


if __name__ == "__main__":
    main()
