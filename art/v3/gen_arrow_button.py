#!/usr/bin/env python3
"""Przycisk-strzałka (ArrowButton, 22.12.2026, Grafik, ROBOCZE) – sama okrągła pieczęć firmowa, bez płytki.

assets/ui/arrow/arrow_<rodzaj>[_hover|_press|_off].png
  rodzaj: fwd – naprzód (Ø 108), back – wstecz (Ø 94), small – wstecz w paskach i panelach (Ø 64)
Koło z giloszem i strzałką wycięte z wzorca art/v3/src/arrow_stone_wzorzec.png, przemalowane w barwy sztandaru
z nazwą ekranu, znak powiększony. Grafika gładka: zapis ×2, filtr liniowy. Wokół koła margines BLEED na obrys i cień –
taki sam w ArrowButton.BLEED. Manifest: wpisy `ui_arrow_*` w data/assets.json.
Użycie: python3 art/v3/gen_arrow_button.py
"""
import json
import os
import re

import numpy as np
from PIL import Image
from scipy import ndimage

import gen_char_begin as cb

OUT = os.path.join(cb.REPO, "assets/ui/arrow")
SRC = os.path.join(cb.REPO, "art/v3/src/arrow_stone_wzorzec.png")  # wiersz 2: pieczęć z jasnymi pierścieniami
STATES = ("", "_hover", "_press", "_off")
FACE = {"fwd": 108, "back": 94, "small": 64}  # średnica koła (px ekranu)
BLEED = 10  # margines klatki z każdej strony (px ekranu)
TILE = {"fwd": (166, 896), "back": (946, 896), "small": (946, 896)}  # kafel w arkuszu
BOX, C, R_IN, R = 602, 301, 166, 249  # bok kafla, środek, promień pola znaku, promień pieczęci (px wzorca)
MARK = {"fwd": (1.14, 1.5), "back": (1.14, 1.5), "small": (1.2, 1.75)}  # powiększenie strzałki (x, y)
SS = 4  # nadpróbkowanie obrysu, cienia i fokusu

# barwy jak na sztandarze z nazwą ekranu (autor 22.12.2026): tło – sama tkanina sztandaru, strzałka i pierścienie –
# kolor napisu (ScreenBanner: `flesh`); wstecz wygląda tak samo, tylko mniejszy
CLOTH = os.path.join(cb.REPO, "art/v3/src/banner/flag-mid.png")
CLOTH_K = 1.5 * 2  # skala tkaniny na sztandarze (ScreenBanner.SCALE) × zapis ×2
# stan: (barwa znaku, jasność tkaniny); najechanie = tylko trochę jaśniejsze tło (autor: nic więcej)
LOOK = {"": ("flesh", 1.0), "_hover": ("flesh", 1.4), "_press": ("flesh-dark", 0.62),
        "_off": ("ash-light", 0.8)}


def cloth(n):
    """Wycinek tkaniny sztandaru n×n px (w pionie środek pasa, bez brzegów)."""
    im = Image.open(CLOTH).convert("RGB")
    im = im.crop((0, 6, im.width, im.height - 6))
    k = max(CLOTH_K, n / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.BICUBIC)
    return np.asarray(im.crop((60, 0, 60 + n, n))).astype(float)


def paint(kind, st):
    """Relief pieczęci w barwach sztandaru: jasne kreski wzorca = znak, reszta = tkanina z cieniem rowków."""
    lum = seal(kind)
    ink, light = LOOK[st]
    mark = np.clip((lum - 72) / 70, 0, 1)[..., None]
    facet = np.clip(0.74 + 0.26 * (lum - 130) / 75, 0.74, 1.0)[..., None]  # ścianki strzałki i wałek pierścienia
    n = lum.shape[0]
    face = FACE[kind] * 2
    base = np.asarray(Image.fromarray(cloth(face).astype(np.uint8)).resize((n, n), Image.BICUBIC)).astype(float)
    if st == "_off":
        base = base.mean(-1, keepdims=True).repeat(3, -1)
    groove = np.clip(lum / 52, 0.3, 1.0)[..., None]
    return base * light * groove * (1 - mark) + np.float64(cb.rgb(ink)) * facet * mark


def seal(kind):
    """Pieczęć z wzorca jako jasność (koło w kwadracie 2R), ze strzałką powiększoną do pola znaku."""
    x, y = TILE[kind]
    im = Image.open(SRC).convert("L").crop((x, y, x + BOX, y + BOX))
    a = np.asarray(im).astype(float)
    n = 2 * R_IN
    kx, ky = MARK[kind]
    big = im.crop((C - R_IN, C - R_IN, C + R_IN, C + R_IN)).resize((round(n * kx), round(n * ky)), Image.LANCZOS)
    ox, oy = (big.width - n) // 2, (big.height - n) // 2
    mark = np.asarray(big).astype(float)[oy:oy + n, ox:ox + n]
    yy, xx = np.mgrid[0:n, 0:n]
    rad = np.hypot(xx - R_IN, yy - R_IN)
    flat = float(np.median(a[C - 140:C - 110, C - 30:C + 30]))
    near = ndimage.binary_dilation((mark > 125) & (rad < R_IN - 4), iterations=10)  # znak z ciemnym obrysem
    sub = a[C - R_IN:C + R_IN, C - R_IN:C + R_IN]
    inner = rad < R_IN - 3
    sub[inner] = np.where(near, mark, flat)[inner]
    a[C - R_IN:C + R_IN, C - R_IN:C + R_IN] = sub
    return a[C - R:C + R, C - R:C + R]


def disc(n, r):
    yy, xx = np.mgrid[0:n, 0:n]
    c = (n - 1) / 2
    return np.clip(r - np.hypot(xx - c, yy - c) + 0.5, 0, 1)


def over(dst, col, al):
    """Warstwa koloru `col` z kryciem `al` na RGBA (float, alfa 0–1)."""
    a0 = dst[..., 3]
    a1 = al + a0 * (1 - al)
    rgb = np.asarray(col, float) * al[..., None] + dst[..., :3] * (a0 * (1 - al))[..., None]
    dst[..., :3] = rgb / np.maximum(a1, 1e-6)[..., None]
    dst[..., 3] = a1


def frame(kind, st):
    px = (FACE[kind] + 2 * BLEED) * 2  # klatka ×2
    n, k = px * SS // 2, SS  # k = px roboczych na px ekranu
    out = np.zeros((n, n, 4))
    r = FACE[kind] * k / 2
    drop = 1 if st == "_press" else 3
    sh = ndimage.gaussian_filter(np.roll(disc(n, r + k), drop * k, 0), 2.4 * k)
    over(out, cb.rgb("ink"), sh * 0.7)
    over(out, cb.rgb("void"), disc(n, r + 1.5 * k))
    col = paint(kind, st)
    w = round(2 * r)
    face = np.asarray(Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).resize((w, w), Image.LANCZOS)).astype(float)
    full = np.zeros((n, n, 3))
    o = (n - w) // 2
    full[o:o + w, o:o + w] = face
    over(out, full, disc(n, r - 0.5))
    out[..., :3] *= out[..., 3:]  # skalowanie z alfą wstępnie przemnożoną – bez ciemnej obwódki
    ch = [np.asarray(Image.fromarray(out[..., i].astype(np.float32)).resize((px, px), Image.BOX)) for i in range(4)]
    a = np.clip(ch[3], 0, 1)
    rgba = [np.clip(c / np.maximum(a, 1e-6), 0, 255) for c in ch[:3]] + [a * 255]
    return Image.fromarray(np.stack(rgba, -1).round().astype(np.uint8), "RGBA")


def manifest(names):
    path = os.path.join(cb.REPO, "data/assets.json")
    data = json.load(open(path, encoding="utf-8"))
    keep = [e for e in data["assets"] if not e["id"].startswith("ui_arrow_")]
    for n, w in names.items():
        keep.append({"id": "ui_arrow_" + n, "file": f"assets/ui/arrow/arrow_{n}.png", "size": [w, w], "scale": 1, "frames": 1,
                     "category": "Interfejs", "status": "placeholder",
                     "source": "art/v3/gen_arrow_button.py (z art/v3/src/arrow_stone_wzorzec.png, 22.12.2026 – ROBOCZE)",
                     "note": "Przycisk-strzałka (ArrowButton): okrągła pieczęć, rodzaj_stan. Gładka, zapis ×2, filtr "
                             "liniowy; margines 10 px ekranu na cień.", "display_scale": 0.5, "filter": "linear"})
    data["assets"] = keep
    with open(path, "w", encoding="utf-8") as fh:
        text = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
        # `crops` w jednym wierszu, jak w pliku
        fh.write(re.sub(r'("crops": )(\[(?:[^"{}]*?)\])(?=,?\n      ["}]|\n    })',
                        lambda m: m[1] + json.dumps(json.loads(m[2])), text))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = {}
    for kind in FACE:
        for st in STATES:
            im = frame(kind, st)
            im.save(os.path.join(OUT, f"arrow_{kind}{st}.png"))
            names[kind + st] = im.width
    manifest(names)
