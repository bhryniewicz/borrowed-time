#!/usr/bin/env python3
"""Rama pieczęci z gwiazdkami dla utajnionego wiersza AKT PRACOWNIKA (22.12.2026, Grafik, ROBOCZE).

Środkowy pas arkusza art/v3/src/redacted_strips_wzorzec.png (zielone tło-klucz) → assets/ui/staff_file/veil_frame.png
i niższa veil_frame_low.png (gdy pod ramą stoi lista wymagań). Jeden tusz `scab`, przetarcia tylko w alfie – bez
zielonej obwódki. Zapis ×2, filtr liniowy. Rozmiary jak w StaffFileVeil. Manifest: `staff_file_veil*`.
Użycie: python3 art/v3/gen_staff_veil.py
"""
import json
import os
import re

import numpy as np
from PIL import Image

import gen_char_begin as cb

SRC = os.path.join(cb.REPO, "art/v3/src/redacted_strips_wzorzec.png")
OUT = os.path.join(cb.REPO, "assets/ui/staff_file")
BOX = (164, 622, 2332, 1042)  # pas z ramą w arkuszu
STAR_W = 170  # gwiazdka: od wewnętrznej kreski, px arkusza
STAR_X0 = 62
W = 738  # szerokość kolumny tekstu (StaffFileRow)
SIZES = {"veil_frame": (92, 1.0), "veil_frame_low": (68, 0.8)}  # wysokość (px ekranu), skala gwiazdki


def ink_alpha():
    """Krycie tuszu z klucza: zielony kanał tła 255, tuszu ok. 32."""
    a = np.asarray(Image.open(SRC).convert("RGB").crop(BOX)).astype(float)
    al = np.clip((225 - a[..., 1]) / 180, 0, 1)
    ys, xs = np.where(al > 0.5)
    return al[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def frame(h, star_k):
    al = ink_alpha()
    sh, sw = al.shape
    k = W * 2 / sw
    stars = []
    for x0 in (STAR_X0, sw - STAR_X0 - STAR_W):  # gwiazdki osobno, żeby nie ścisnąć ich z ramą
        y0, y1 = sh // 2 - 80, sh // 2 + 80
        s = al[y0:y1, x0:x0 + STAR_W].copy()
        ys, xs = np.where(s > 0.5)
        stars.append((x0 + xs.min(), s[ys.min():ys.max() + 1, xs.min():xs.max() + 1]))
        al[y0:y1, x0:x0 + STAR_W] = 0
    keep = round(h * 2 / k)
    top = keep // 2
    al = np.vstack([al[:top], al[sh - (keep - top):]])  # środek boków wycięty, rogi i przetarcia bez zmian
    im = Image.fromarray((al * 255).astype(np.uint8)).resize((W * 2, h * 2), Image.LANCZOS)
    for x0, s in stars:
        w, hh = round(s.shape[1] * k * star_k), round(s.shape[0] * k * star_k)
        st = Image.fromarray((s * 255).astype(np.uint8)).resize((w, hh), Image.LANCZOS)
        im.paste(st, (round((x0 + s.shape[1] / 2) * k - w / 2), h - hh // 2))
    out = Image.new("RGBA", im.size, tuple(int(c) for c in cb.rgb("scab")) + (255,))
    out.putalpha(im)
    return out


def manifest():
    path = os.path.join(cb.REPO, "data/assets.json")
    data = json.load(open(path, encoding="utf-8"))
    new = [{"id": "staff_file_" + n.replace("_frame", ""), "file": f"assets/ui/staff_file/{n}.png",
            "size": [W * 2, h * 2], "scale": 1, "frames": 1, "category": "Interfejs", "status": "placeholder",
            "source": "art/v3/gen_staff_veil.py (z art/v3/src/redacted_strips_wzorzec.png, 22.12.2026 – ROBOCZE)",
            "note": "Utajniony wiersz AKT PRACOWNIKA: pusta rama pieczęci z gwiazdkami. Zapis ×2.",
            "display_scale": 0.5, "filter": "linear"} for n, (h, _) in SIZES.items()]
    ids = [e["id"] for e in new]
    keep = [e for e in data["assets"] if e["id"] not in ids]
    at = next(i for i, e in enumerate(keep) if e["id"] == "staff_file_tabs") + 1
    data["assets"] = keep[:at] + new + keep[at:]
    text = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    with open(path, "w", encoding="utf-8") as fh:
        # `crops` w jednym wierszu, jak w pliku
        fh.write(re.sub(r'("crops": )(\[(?:[^"{}]*?)\])(?=,?\n      ["}]|\n    })',
                        lambda m: m[1] + json.dumps(json.loads(m[2])), text))


if __name__ == "__main__":
    for n, (h, star_k) in SIZES.items():
        frame(h, star_k).save(os.path.join(OUT, n + ".png"))
    manifest()
