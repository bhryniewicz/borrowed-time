#!/usr/bin/env python3
"""Tytuł menu głównego (18.12.2026, autor: „napis fancy jak przy animacjach wygranych”) + ikona menu w rogu HUD.

Tytuł: krój „ostrze” okrzyków wygranych v2 (art/anim_v3/reels_bonus_src/wygrane_v2/font.py – tylko czytany):
kość z zaciekami krwi, obrys void + krwawa obwódka, cień w prawo-dół, fazowanie z lewej-góry. Barwy tylko z 21
tokenów i przejść między nimi (miękka alfa – filtr liniowy). Ruch (wbicie ze smugą, rozżarzenie, połysk, żar)
robi kod: scripts/ui/menu_title.gd + shaders/reel_winfx_text.gdshader.

  assets/ui/menu/menu_title.png       – napis kolorowy (id menu_title)
  assets/ui/menu/menu_title_face.png  – lico liter (maska bone, bez obrysu) – połysk i rozżarzenie (menu_title_face)

Ikona menu w rogu prawego panelu (wariant R1): klepsydra z symbolu bębna (assets/ui/reels/sym_hourglass.png)
w ramce-kole – osobna tekstura hud_menu_button (żeby różniła się od symbolu na bębnach).

  assets/ui/menu/hud_menu_button.png  – 88×88 (na ekranie 44×44, filtr liniowy)

Użycie: python3 art/menu/gen_menu_title.py
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "art/anim_v3/reels_bonus_src/wygrane_v2"))
import font  # noqa: E402

OUT = os.path.join(ROOT, "assets/ui/menu")
TITLE = "BORROWED TIME"
CAP = 104  # wysokość wersalika (px ekranu)


def u8(a):
    return (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)


def title():
    rgba, face, _pen = font.style(TITLE, CAP, "blood", meta=True)
    Image.fromarray(u8(rgba), "RGBA").save(os.path.join(OUT, "menu_title.png"))
    f = np.zeros(face.shape + (4,), np.float32)
    f[..., :3] = 1.0
    f[..., 3] = np.minimum(face, (rgba[..., 3] > 0).astype(np.float32))
    Image.fromarray(u8(f), "RGBA").save(os.path.join(OUT, "menu_title_face.png"))
    return rgba.shape[1], rgba.shape[0]


def menu_button():
    """Klepsydra bębna w okrągłej ramce z żelaza (void/iron-shadow/panel/ash-light) – nadpróbkowanie ×4."""
    n, ss = 88, 4
    big = n * ss
    P = {k: tuple(int(v * 255 + 0.5) for v in font.P[k]) for k in font.P}
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = big / 2
    r = big / 2 - 2 * ss
    d.ellipse((c - r, c - r, c + r, c + r), fill=P["void"] + (255,))
    d.ellipse((c - r + 3 * ss, c - r + 3 * ss, c + r - 3 * ss, c + r - 3 * ss), fill=P["ash-light"] + (255,))
    d.ellipse((c - r + 6 * ss, c - r + 6 * ss, c + r - 4 * ss, c + r - 4 * ss), fill=P["iron-shadow"] + (255,))
    d.ellipse((c - r + 6 * ss, c - r + 6 * ss, c + r - 6 * ss, c + r - 6 * ss), fill=P["void-deep"] + (255,))
    # cztery nity
    for ang in (45, 135, 225, 315):
        a = np.deg2rad(ang)
        x, y = c + np.cos(a) * (r - 4.5 * ss), c + np.sin(a) * (r - 4.5 * ss)
        d.ellipse((x - 2 * ss, y - 2 * ss, x + 2 * ss, y + 2 * ss), fill=P["bone-shade"] + (255,))
        d.ellipse((x - 1 * ss, y, x + 2 * ss, y + 2 * ss), fill=P["flesh-dark"] + (255,))
    im = im.resize((n, n), Image.LANCZOS)
    sym = Image.open(os.path.join(ROOT, "assets/ui/reels/sym_hourglass.png")).convert("RGBA")
    k = 58
    sym = sym.resize((k, round(sym.height * k / sym.width)), Image.LANCZOS)
    im.alpha_composite(sym, ((n - sym.width) // 2, (n - sym.height) // 2))
    im.save(os.path.join(OUT, "hud_menu_button.png"))
    return n, n


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    print("menu_title", title())
    print("hud_menu_button", menu_button())
