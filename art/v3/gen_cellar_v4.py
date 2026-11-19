#!/usr/bin/env python3
"""Piwnica v4 (przegląd 13.11, Z05/Z14/Z22, D222): grafiki pola do dołu ekranu, słupa z łańcuchem i drzwi.

Źródło: tło Piwnicy (od autora 19.11 „Blood-Stained Gothic Dungeon Arena”, master 1438×1094 w `art/v3/src/cellar5-bg-master.png`;
zastąpiło Dungeon Arena z 15.11 i `cellar4-bg`) – skalowane „cover” do szerokości 1548 (×1.324, NEAREST – piksele ostre, decyzja autora 15.11) i przycięte do 1080 od góry
(odpada ~107 px dolnego gzymsu), wynik w `art/v3/src/cellar4-bg.png`; drzwi `assets/sprites/v3/backroom/door.png` (v3 Backroom/door.png).

Wynik (assets/sprites/v3/cellar/):
- `cellar_floor_v4.png` (+ `_reduced`) – całe pole Piwnicy v4 1548×1080 (ilustracja v3, filtr liniowy),
- `cellar_wall_v4.png` (+ `_reduced`) – górny pas ściany (wiersze 0–183) nad idącymi ofiarami,
- `cellar_side_wall_v4.png` (+ `_reduced`) – prawy panel jako ta sama ściana: wycinek tła x 1180…1536
  przyciemniony do `void` w 55 % (makieta `.side:before`), 356×1080,
- `cellar_chute_light.png` – PLACEHOLDER: jedyne światło nad Zsypem (zielono-czerwona poświata, alfa),
- `cellar_door_closed.png` – PLACEHOLDER: drzwi Zaplecza zamknięte (skrzydło z door.png rozciągnięte na otwór);
  uchylone = oryginalne door.png (`map_door`),
- `cellar_beam_v4.png`, `cellar_beam_chain.png` – PLACEHOLDER: słup 32 px i łańcuch płasko w tokenach palety
  (makieta `.beam`, `.chain`) do czasu ilustracji v3.

Krew ograniczona: reguła G8 (czerwień krwi → brudny brąz) jak `gen_j4p.deblood`, wektorowo.

Użycie: python3 art/v3/gen_cellar_v4.py
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC_MASTER = os.path.join(ROOT, "art/v3/src/cellar5-bg-master.png")  # 19.11: Blood-Stained Gothic Dungeon Arena (autor)
SRC_BG = os.path.join(ROOT, "art/v3/src/cellar4-bg.png")
BG_SIZE = (1548, 1080)
SRC_DOOR = os.path.join(ROOT, "assets/sprites/v3/backroom/door.png")
OUT = os.path.join(ROOT, "assets/sprites/v3/cellar")
WALL_H = 184  # wiersze 0–183: cellar_wall (0–178) przesunięty o 4 + ściek pod listwą
SIDE_X = (1180, 1536)
SIDE_DARK = 0.55

PAL = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in
       json.load(open(os.path.join(ROOT, "art/palette.json")))["colors"].items()}


def save(img: Image.Image, name: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, img.size)


def deblood(img: Image.Image) -> Image.Image:
    """G8: czerwień krwi (odcień czerwony, s ≥ 0.4, v > 0.15) → s 0.24, h 0.06, v·0.8 + 0.06."""
    a = np.asarray(img.convert("RGBA")).astype(float) / 255.0
    rgb = a[..., :3]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    red = (r >= mx - 1e-6) & (((g - b) / np.maximum(mx - mn, 1e-6)) < 0.3) & (((b - g) / np.maximum(mx - mn, 1e-6)) < 0.3)
    m = red & (s >= 0.4) & (mx > 0.15)
    v = np.minimum(1.0, mx * 0.8 + 0.06)
    # hsv(0.06, 0.24, v) → rgb
    hh = 0.06 * 6.0
    f = hh - np.floor(hh)
    p = v * (1 - 0.24)
    q = v * (1 - 0.24 * f)
    t = v * (1 - 0.24 * (1 - f))
    nr, ng, nb = v, t, p  # sektor 0 (h < 1/6)
    del q
    out = a.copy()
    out[..., 0] = np.where(m, nr, r)
    out[..., 1] = np.where(m, ng, g)
    out[..., 2] = np.where(m, nb, b)
    return Image.fromarray((out * 255).round().astype(np.uint8))


def darken(img: Image.Image, k: float) -> Image.Image:
    a = np.asarray(img.convert("RGBA")).astype(float)
    void = np.array(PAL["void"], float)
    a[..., :3] = a[..., :3] * (1 - k) + void * k
    return Image.fromarray(a.round().astype(np.uint8))


def chute_light() -> Image.Image:
    """Poświata nad Zsypem 260×200: zewnętrzna `blood`, rdzeń `grace` (decyzja autora – zielono-czerwone światło)."""
    w, h = 260, 200
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    cx, cy = w / 2, 70.0
    d = np.sqrt(((xx - cx) / (w / 2)) ** 2 + ((yy - cy) / (h * 0.62)) ** 2)
    outer = np.clip(1 - d, 0, 1) ** 1.6
    core = np.clip(1 - d * 2.6, 0, 1) ** 1.4
    blood = np.array(PAL["blood"], float)
    grace = np.array(PAL["grace"], float)
    a = np.zeros((h, w, 4), float)
    mix = np.clip(core * 1.4, 0, 1)[..., None]
    a[..., :3] = blood * (1 - mix) + grace * mix
    a[..., 3] = np.clip(outer * 0.42 + core * 0.35, 0, 0.75) * 255
    return Image.fromarray(a.round().astype(np.uint8))


def door_closed() -> Image.Image:
    """Zamknięte drzwi: skrzydło z door.png (x 18–76, w otworze łuku) rozciągnięte na cały otwór (x 18–198)."""
    d = Image.open(SRC_DOOR).convert("RGBA")
    a = np.asarray(d).copy()
    leaf = Image.fromarray(a[40:350, 20:74])
    wide = np.asarray(leaf.resize((178 - 0, 310), Image.LANCZOS))
    out = a.copy()
    # otwór: piksele jasne (zasłona światła) – zastąp skrzydłem, rama łuku zostaje
    region = out[40:350, 20:198]
    lum = region[..., :3].astype(int).sum(axis=2)
    # cały otwór łuku (bez ciemnych kamieni ramy i przezroczystego tła): jasna zasłona i stare skrzydło → nowe
    bright = (lum > 150) & (region[..., 3] > 200)
    region[bright] = wide[bright]
    out[40:350, 20:198] = region
    return Image.fromarray(out)


def beam() -> Image.Image:
    """Słup 32×1080 (makieta `.beam`): ink 4 | flesh 6 | flesh-dark | scab 6 | ink 4, słoje scab, 3 śruby."""
    w, h = 32, 1080
    a = np.zeros((h, w, 4), np.uint8)
    a[..., 3] = 255
    a[..., :3] = PAL["flesh-dark"]
    a[:, 0:4, :3] = PAL["ink"]
    a[:, 28:32, :3] = PAL["ink"]
    a[:, 4:10, :3] = PAL["flesh"]
    a[:, 22:28, :3] = PAL["scab"]
    for x, y0, hh in [(8, 40, 180), (15, 260, 120), (8, 430, 220), (15, 700, 160), (8, 900, 150)]:
        a[y0:y0 + hh, x + 4:x + 7, :3] = PAL["scab"]
    for y in (120, 528, 940):
        a[y:y + 20, 6:26, :3] = PAL["ink"]
        a[y + 3:y + 17, 9:23, :3] = PAL["ash-light"]
        a[y + 14:y + 17, 9:23, :3] = PAL["wall-seam"]
        a[y + 3:y + 17, 20:23, :3] = PAL["wall-seam"]
    return Image.fromarray(a)


def chain() -> Image.Image:
    """Łańcuch 24×500 (makieta `.chain`): hak u góry i u dołu, ogniwa na przemian płaskie (18×30) i boczne (6)."""
    w, h = 24, 500
    a = np.zeros((h, w, 4), np.uint8)

    def rect(x0, y0, x1, y1, col):
        a[y0:y1, x0:x1, :3] = PAL[col]
        a[y0:y1, x0:x1, 3] = 255

    def hook(y):
        rect(0, y, 24, y + 16, "ink")
        rect(3, y + 3, 21, y + 13, "ash-light")
        rect(3, y + 10, 21, y + 13, "wall-seam")

    def link(y):  # ogniwo płaskie: obrys ink, krawędź ash-light 4, wnętrze puste; narożniki schodkiem
        rect(1, y, 23, y + 30, "ink")
        rect(3, y + 2, 21, y + 28, "ash-light")
        rect(7, y + 6, 17, y + 24, "ink")
        a[y + 8:y + 22, 9:15, 3] = 0
        for (cx, cy) in [(1, y), (21, y), (1, y + 28), (21, y + 28)]:
            a[cy:cy + 2, cx:cx + 2, 3] = 0

    def side(y):
        rect(8, y, 16, y + 22, "ink")
        rect(10, y + 2, 14, y + 20, "ash-light")

    hook(0)
    y = 14
    k = 0
    while y < h - 30:
        if k % 2 == 0:
            link(y)
            y += 22
        else:
            side(y)
            y += 22
        k += 1
    hook(h - 16)
    return Image.fromarray(a)


def fit_master() -> None:
    """Master dowolnego rozmiaru → BG_SIZE: skala „cover” po szerokości/wysokości, przycięcie od góry (ściana zostaje)."""
    m = Image.open(SRC_MASTER).convert("RGB")
    k = max(BG_SIZE[0] / m.width, BG_SIZE[1] / m.height)
    big = m.resize((round(m.width * k), round(m.height * k)), Image.NEAREST)  # 15.11: piksele ostre (decyzja autora)
    x0 = (big.width - BG_SIZE[0]) // 2
    big.crop((x0, 0, x0 + BG_SIZE[0], BG_SIZE[1])).save(SRC_BG, optimize=True)
    print("cellar4-bg", BG_SIZE, "k", round(k, 4))


def main() -> None:
    fit_master()
    bg = Image.open(SRC_BG).convert("RGBA")
    assert bg.size == BG_SIZE, bg.size
    red = deblood(bg)
    save(bg, "cellar_floor_v4")
    save(red, "cellar_floor_v4_reduced")
    save(bg.crop((0, 0, bg.width, WALL_H)), "cellar_wall_v4")
    save(red.crop((0, 0, bg.width, WALL_H)), "cellar_wall_v4_reduced")
    box = (SIDE_X[0], 0, SIDE_X[1], 1080)
    save(darken(bg.crop(box), SIDE_DARK), "cellar_side_wall_v4")
    save(darken(red.crop(box), SIDE_DARK), "cellar_side_wall_v4_reduced")
    save(chute_light(), "cellar_chute_light")
    save(door_closed(), "cellar_door_closed")
    save(beam(), "cellar_beam_v4")
    save(chain(), "cellar_beam_chain")


if __name__ == "__main__":
    main()
