#!/usr/bin/env python3
"""ZNAK ZNISZCZONEJ PUŁAPKI (30.12.2026, ROBOCZE): trójkątna pieczątka z wykrzyknikiem. Ten sam odcisk i tusz co stemple
bez słów (art/v3/gen_stamp_signs.py, gen_undevil_stamp.py: gruba ramka, cienka linia, ubytki), pod spodem ciemna
podkładka, żeby znak był czytelny na bryle.

Użycie: python3 art/v3/three/trap_damage/stamp.py [plik] && godot --headless --import
        domyślnie assets/ui/stamp/stamp_trap_broken.png
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
import gen_undevil_stamp as g  # noqa: E402

W, H, SEED, WEAR = 512, 464, 12, 0.5
A, B, C = (256, 22), (492, 438), (20, 438)  # czubek, prawy i lewy dół
CUT = 26  # ścięte rogi, jak wycięte z gumy
VOID = next(t["value"] for t in json.loads((g.ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
            if t["name"] == "void")


def tri(inset, cut=CUT):
    """Trójkąt wsunięty o `inset` px, z rogami ściętymi o `cut`."""
    p = np.array([A, B, C], float)
    mid = p.mean(0)
    r = np.linalg.norm(p[1] - p[0]) / (2 * 3 ** 0.5)  # promień okręgu wpisanego
    p = mid + (p - mid) * (1 - inset / r)
    out = []
    for i in range(3):
        for j in (i - 1, (i + 1) % 3):
            d = p[j] - p[i]
            out.append(p[i] + d / np.linalg.norm(d) * cut)
    return out


def sign(w, h, _box):
    k = w / W
    fill = lambda pts: g._poly([(x * k, y * k) for x, y in pts], w, h)
    m = fill(tri(0)) - fill(tri(33, 14))
    m = np.maximum(m, fill(tri(44, 10)) - fill(tri(52, 8)))
    m = np.maximum(m, fill([(226, 184), (286, 184), (273, 322), (239, 322)]))
    return np.maximum(m, fill([(233, 338), (279, 338), (279, 382), (233, 382)]))


def render():
    old, g.sign_mask = g.sign_mask, sign
    rgb, a = g.imprint(W, H, (20, 22, 492, 438), False, SEED, g.INK_DARK, WEAR)
    g.sign_mask = old
    back = cv2.GaussianBlur(g._poly(tri(-9, CUT), W, H), (0, 0), 1.2) * 0.88
    dark = np.array([int(VOID[i:i + 2], 16) for i in (1, 3, 5)]) / 255
    al = a + back * (1 - a)
    out = (rgb * a[..., None] + dark * (back * (1 - a))[..., None]) / np.maximum(al, 1e-4)[..., None]
    return Image.fromarray((np.clip(np.dstack([out, al]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else g.OUT / "stamp_trap_broken.png"
    render().save(path, optimize=True)
    print(path)
