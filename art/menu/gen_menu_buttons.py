#!/usr/bin/env python3
"""Przyciski menu głównego (Grafik, 22.12.2026, ROBOCZE): kamienne tabliczki i kwitki UNDEVIL.

assets/ui/menu/btn/
  slab_1..5.png (460×68), slab_large.png (460×104) – ten sam kamień co kamienie wyboru postaci (CharStoneRow): płyty
    `reel_0…8` z side-panel-top.png, w tej samej skali; krótkie boki z dwóch różnych płyt, środek zszyty z kolejnych.
    Prostokąt – rogi ścina gra (MenuStoneButton), rdzawe piksele zamienione na szary rant.
  slip_1..4.png (440×66), slip_large.png (440×100) – kwitek z bloczka: papier druków firmy, z lewej odcinek
    z pieczęcią UNDEVIL i perforacją. Napisy rysuje gra.
Użycie: python3 art/menu/gen_menu_buttons.py
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/v3/makiety"))
import papirus_c_formularz as pc  # noqa: E402
import papirus_wspolne as pw  # noqa: E402

OUT = ROOT / "assets/ui/menu/btn"
V6 = ROOT / "assets/ui/side_panel/v6"
SCALE = 1.25  # jak kamień postaci na ekranie (104 px z ~83 px źródła)
CAP, SEAM = 40, 16  # szerokość końca i zakład szwu (px źródła)
RUST_TO = (75, 74, 90)  # ash-light
STUB = 62  # odcinek kwitka (px)


def stones():
    top = np.asarray(Image.open(V6 / "side-panel-top.png").convert("RGB"), np.float32).copy()
    r, b = top[..., 0], top[..., 2]
    top[r > b + 4] = RUST_TO
    slots = json.loads((V6 / "side-panel-slots.json").read_text())
    out = []
    for i in range(9):
        x, y, w, h = slots[f"reel_{i}"]
        out.append(top[y + 2:y + h - 2, x + 2:x + w - 2])
    return out


def squash(st, h):
    """Niższy kamień: góra i dół płyty z własnym rantem, szew w połowie."""
    k = SEAM // 2
    a, b = st[:h // 2 + k], st[len(st) - (h - h // 2) - k:]
    t = np.linspace(0, 1, 2 * k)[:, None, None]
    return np.concatenate([a[:-2 * k], a[-2 * k:] * (1 - t) + b[:2 * k] * t, b[2 * k:]])


def slab(name, w, h, order):
    sw, sh = round(w / SCALE), round(h / SCALE)
    st = [squash(s, sh) for s in stones()]
    img = st[order[0]][:, :CAP + SEAM]
    rest = order[1:-1]
    n = 0
    t = np.linspace(0, 1, SEAM)[None, :, None]

    def join(a, b):
        return np.concatenate([a[:, :-SEAM], a[:, -SEAM:] * (1 - t) + b[:, :SEAM] * t, b[:, SEAM:]], axis=1)

    while img.shape[1] < sw - CAP:
        s = st[rest[n % len(rest)]]
        piece = s[:, 14:-14]
        if n % 3 == 1:
            piece = piece[:, ::-1]
        img = join(img, piece)
        n += 1
    end = st[order[-1]][:, -(CAP + SEAM):]
    img = join(img[:, :sw - CAP], end)
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    im.save(OUT / f"{name}.png", optimize=True)
    print(name, im.size)


def slip(name, w, h, seed):
    rgb = pw.paper_rgb(h, w, h, seed, **pc.PAPER, stain_k=0.45, fib_k=0.55, blot=(40.0, 30.0))
    m = pw.mask_from_edges(h, w, pw.edge_profile(h, h, seed + 1, 0.8, 0.4) + 3,
                           pw.edge_profile(h, h, seed + 2, 0.8, 0.4) + 3)
    y, x = np.arange(h)[:, None] + 0.5, np.arange(w)[None, :] + 0.5
    m = m * np.clip(y - 3, 0, 1) * np.clip(h - 3 - y, 0, 1)
    for hy in np.arange(8, h, 10.0):  # prawy brzeg wydarty z bloczka
        m = m * np.clip(np.hypot(x - (w - 2), y - hy) - 3.4, 0, 1)
    for hy in np.arange(9, h - 5, 7.0):  # perforacja odcinka
        m = m * (1 - 0.8 * np.clip(1.9 - np.hypot(x - STUB, y - hy), 0, 1))
    rgb = pw.edge_darken(rgb, m, (170, 140, 128), 14.0, 0.2)
    rgb = pw.edge_darken(rgb, m, (120, 92, 84), 2.0, 0.4, rim=0.45, rim_col=(110, 84, 78))
    img = pw.to_rgba(rgb, m)
    ink = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ink)
    d.rectangle([STUB + 10, h - 13, w - 16, h - 12], fill=pc.PRINT + (190,))
    d.line([(STUB + 10, h - 9), (w - 16, h - 9)], fill=pc.PRINT + (110,))
    side = 46
    st = Image.open(ROOT / "assets/ui/stamp/undevil_stamp.png").convert("RGBA")
    st = st.crop(st.getchannel("A").getbbox())
    k = side / max(st.size)
    st = st.resize((round(st.width * k), round(st.height * k)), Image.LANCZOS)
    st = st.rotate(-9 + (seed % 5) * 5, Image.BICUBIC, expand=True)
    ink.alpha_composite(st, (max(5, (STUB - st.width) // 2 + 2), (h - st.height) // 2))
    a = np.asarray(ink, np.float32).copy()
    a[..., 3] *= np.asarray(img.getchannel("A"), np.float32) / 255 * 0.92
    img.alpha_composite(Image.fromarray(a.astype(np.uint8), "RGBA"))
    img.save(OUT / f"{name}.png", optimize=True)
    print(name, img.size)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for i, o in enumerate([(0, 4, 7, 2, 5), (3, 8, 1, 6, 4), (6, 2, 0, 5, 7), (1, 5, 3, 7, 8), (4, 6, 8, 0, 2)]):
        slab(f"slab_{i + 1}", 460, 68, o)
    slab("slab_large", 460, 104, (7, 0, 5, 8, 1))
    for i in range(4):
        slip(f"slip_{i + 1}", 440, 66, 31 + i * 6)
    slip("slip_large", 440, 100, 77)
