#!/usr/bin/env python3
"""Pakiet J4-P (prawy panel Piwnicy J4, v3, 09.11.2026): wycięcie ilustracji z elementów makiety J4.

Źródło: ~/Downloads/borrowed-time-v3-game/assets/UI (kart kategorii 312×392 i side-panel.webp – 2× ekranu) oraz
zrzuty Screens/cellar-j4/{cellar,alarm,paused}.webp (1× ekranu – tylko tło niszy w alarmie i pauzie).
Wynik: assets/sprites/v3/j4/*.png – ilustracje v3 (alfa, filtr liniowy, display_scale 0.5 = rozmiar ekranu 1×).
Chrome (ramki kart, nazwy, linie stanu, czerwone znaczniki, tabliczka czasu) rysuje UI w Godocie – nie ma go w PNG.

Użycie: python3 art/v3/gen_j4p.py [katalog paczki v3]
"""
import colorsys
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/Downloads/borrowed-time-v3-game")
UI = os.path.join(SRC, "assets/UI")
SCR = os.path.join(SRC, "assets/Screens/cellar-j4")
OUT = os.path.join(ROOT, "assets/sprites/v3/j4")

# Karta kategorii (2×): obrys ink 8, ramka 6, ink 4 → wnętrze x 18..294; ilustracja od y 18 do linii (304 / 252).
CARD_IN_X = (18, 294)
CARDS = {  # id → (plik, dół ilustracji, znacznik w rogu do zamalowania)
    "build": ("category-card-build.png", 304, True),
    "schematics": ("category-card-schematics.png", 252, True),
    "helpers": ("category-card-helpers.png", 252, True),
    "demon": ("category-card-demon.png", 252, False),
    "envelopes": ("category-card-envelopes.png", 252, False),
    "perk_tree": ("category-card-perk-tree.png", 252, False),
}
REDUCED = ("build", "helpers", "perk_tree")  # krew na ilustracji → wariant _reduced (F4)

# Nisza klepsydry: prostokąt ekranu (1640, 28)–(1828, 212) = 188×184 px → 2× 376×368.
# side-panel.webp (2×) leży na ekranie od (1572, 28) – dopasowane po klepsydrze (hourglass-time.png w (220, 28)).
NICHE = (1640, 28, 1828, 212)
SP_ORIGIN = (1572, 28)
HG_AT = (1682, 42)  # klepsydra 104×156 (plik 208×312) na ekranie


def save(img: Image.Image, name: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, img.size)


def card_art(key: str) -> Image.Image:
    fname, bottom, marker = CARDS[key]
    a = np.asarray(Image.open(os.path.join(UI, fname)).convert("RGB")).copy()
    if marker:
        # znacznik (czerwony kwadrat z obrysem i cieniem) zachodzi na róg ilustracji x 256..294, y 18..46 –
        # zamalowany płaskim tłem ilustracji (piksel z lewego górnego rogu wnętrza); znacznik rysuje UI.
        a[18:46, 256:294] = a[22, 22]
    art = a[18:bottom, CARD_IN_X[0]:CARD_IN_X[1]]
    return Image.fromarray(art).convert("RGBA")


def deblood(img: Image.Image) -> Image.Image:
    """Krew ograniczona – reguła G8: czerwień krwi (odcień czerwony, s ≥ 0.4) → s 0.24, jaśniejszy brudny brąz."""
    a = np.asarray(img).astype(float) / 255.0
    out = a.copy()
    h, w = a.shape[:2]
    for y in range(h):
        for x in range(w):
            r, g, b = a[y, x, :3]
            hh, ss, vv = colorsys.rgb_to_hsv(r, g, b)
            if (hh < 0.05 or hh > 0.95) and ss >= 0.4 and vv > 0.15:
                nr, ng, nb = colorsys.hsv_to_rgb(0.06, 0.24, min(1.0, vv * 0.8 + 0.06))
                out[y, x, :3] = (nr, ng, nb)
    return Image.fromarray((out * 255).round().astype(np.uint8))


def arch_alpha(rgb: np.ndarray) -> np.ndarray:
    """Alfa niszy: zalanie od krawędzi prostokąta po pikselach bliskich tłu panelu (łuk ma czarny obrys)."""
    h, w = rgb.shape[:2]
    bg = rgb[2, 2].astype(int)
    near = np.abs(rgb.astype(int) - bg).sum(axis=2) < 24
    out = np.zeros((h, w), bool)
    stack = [(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0,)]
    while stack:
        y, x = stack.pop()
        if y < 0 or x < 0 or y >= h or x >= w or out[y, x] or not near[y, x]:
            continue
        out[y, x] = True
        stack += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    alpha = np.where(out, 0, 255).astype(np.uint8)
    # miękka krawędź 1 px (ilustracja v3, filtr liniowy)
    img = Image.fromarray(alpha)
    return np.asarray(img)


def niche_normal() -> Image.Image:
    sp = Image.open(os.path.join(UI, "side-panel.webp")).convert("RGB")
    x0 = (NICHE[0] - SP_ORIGIN[0]) * 2
    y0 = (NICHE[1] - SP_ORIGIN[1]) * 2
    crop = sp.crop((x0, y0, x0 + (NICHE[2] - NICHE[0]) * 2, y0 + (NICHE[3] - NICHE[1]) * 2))
    return crop


def niche_from_screen(screen: str, hourglass: str) -> Image.Image:
    sc = Image.open(os.path.join(SCR, screen + ".webp")).convert("RGB").crop(NICHE)
    big = sc.resize(((NICHE[2] - NICHE[0]) * 2, (NICHE[3] - NICHE[1]) * 2), Image.LANCZOS)
    hg = Image.open(os.path.join(UI, hourglass + ".png")).convert("RGB")
    # klepsydra 2× w miejscu ze zrzutu; brzeg 6 px wtopiony w tło (tło zrzutu = tło pliku klepsydry)
    hx, hy = (HG_AT[0] - NICHE[0]) * 2, (HG_AT[1] - NICHE[1]) * 2
    mask = Image.new("L", hg.size, 255)
    m = np.asarray(mask).astype(float)
    f = 6
    for i in range(f):
        v = (i + 1) / (f + 1) * 255
        m[i, :] = np.minimum(m[i, :], v)
        m[-1 - i, :] = np.minimum(m[-1 - i, :], v)
        m[:, i] = np.minimum(m[:, i], v)
        m[:, -1 - i] = np.minimum(m[:, -1 - i], v)
    big.paste(hg, (hx, hy), Image.fromarray(m.astype(np.uint8)))
    return big


def with_alpha(img: Image.Image, alpha_from: Image.Image) -> Image.Image:
    rgb = np.asarray(img.convert("RGB"))
    al = arch_alpha(np.asarray(alpha_from.convert("RGB")))
    return Image.fromarray(np.dstack([rgb, al]))


def main() -> None:
    for key in CARDS:
        art = card_art(key)
        save(art, "j4_cat_" + key)
        if key in REDUCED:
            save(deblood(art), "j4_cat_%s_reduced" % key)
    normal = niche_normal()
    save(with_alpha(normal, normal), "j4_niche")
    for state, hg in (("alarm", "hourglass-time-alarm"), ("paused", "hourglass-time-paused")):
        img = niche_from_screen({"alarm": "alarm", "paused": "paused"}[state], hg)
        save(with_alpha(img, img), "j4_niche_" + state)


if __name__ == "__main__":
    main()
