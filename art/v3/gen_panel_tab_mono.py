#!/usr/bin/env python3
"""Ikony trzech zakładek prawego panelu (MASZYNY · SKLEP · ALEMBIK) – jednokolorowe, ciemnoszare (22.12.2026, autor:
„3 ikony przechodzenia między kategoriami… wszystkie jednokolorowe, ciemnoszare”). Rysunek z arkuszy generatora
(tło-klucz) jak nowe ikony Sklepu i Akt: 4 klasy waloru w odcieniach szarości + pogrubiony ciemny kontur, tylko tokeny palety, alfa 0/255.

Każda komórka siatki wyjścia głosuje klasami pikseli źródła (tło / kontur / cień / ton / światło / blik), kontur ma większą
wagę – kreska przeżywa zmniejszenie; na koniec obrys zewnętrzny 1 px siatki.
Stany: `` spoczynek, `-lit` najechana / aktywna (kość), `-dim` inna otwarta, `-off` zablokowana; Alembik `-ready*` –
bąble w płynie i iskry (komora gotowa).
Wyjście: assets/ui/side_panel/v6/tabs/tab-<id>[-stan].png. Użycie: python3 art/v3/gen_panel_tab_mono.py [katalog]
Stare kolorowe ikony: art/v3/src/panel_tabs_stare/ (gen_panel_tab_icons.py, silnik brył nadal używany gdzie indziej).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/src"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets/ui/side_panel/v6/tabs"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
W, H = 64, 72  # płótno (px ekranu)
PX = 1  # piksel siatki rysunku na płótnie
BOX = {"": (62, 66), "shop": (50, 56)}  # największy prostokąt znaku z obrysem; worek (pełna bryła) mniejszy –
# 24.12.2026 autor: „worek pomniejszony, skalą podobny do poprzednich”; pole ma być bliskie zębatce i butelce
# id: arkusz, wiersze, kolumny, komórka (od 0), percentyle progów cień / ton / światło / blik
ICONS = {
    "machines": ("staff_tabs_wzorzec.png", 2, 5, (1, 0), (10, 38, 86)),
    "shop": ("perk_icons_wzorzec.png", 4, 8, (2, 7), (18, 40, 88)),
    "alembic": ("shop_items_wzorzec.png", 3, 4, (1, 3), (8, 32, 86)),
}
CONTOUR_LUM = 62
CONTOUR_W = 1.7  # waga konturu w głosowaniu
# stan → kontur, cień, ton, światło, blik (w spoczynku blik = światło – najjaśniejsza szarość palety)
STATES = {
    "": ("void-deep", "wall-seam", "panel", "ash-light", "ash-light"),
    "-lit": ("void-deep", "panel", "ash-light", "bone-shade", "bone"),
    "-dim": ("void-deep", "void-2", "wall-seam", "panel", "panel"),
    "-off": ("void-deep", "void-2", "void-2", "wall-seam", "wall-seam"),
}


def rgba(n: str) -> tuple:
    v = TOK[n].lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def classes(sheet: str, rows: int, cols: int, cell: tuple, pct: tuple) -> np.ndarray:
    """Klasy źródła 0 tło, 1 kontur, 2 cień, 3 ton, 4 światło, 5 blik – przycięte do znaku."""
    a = np.asarray(Image.open(SRC / sheet).convert("RGB")).astype(float)
    key = a[2, 2]
    h, w = a.shape[0] // rows, a.shape[1] // cols
    a = a[cell[0] * h:(cell[0] + 1) * h, cell[1] * w:(cell[1] + 1) * w]
    fg = np.sqrt(((a - key) ** 2).sum(2)) > 150
    lab, n = ndimage.label(fg)
    sizes = ndimage.sum(fg, lab, range(1, n + 1))
    fg = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 60])
    if cell == (1, 3) and rows == 3:  # fiolka: bez luźnych końców czerwonego sznurka (w szarości czytały się jak brud)
        fg[:int(h * 0.47), int(w * 0.615):] = False
    # obwódka po kluczu zlicza się do konturu
    rim = fg & ~ndimage.binary_erosion(fg, iterations=3)
    lum = ndimage.median_filter(a @ np.array([0.3, 0.59, 0.11]), 5)
    body = fg & ~rim & (lum >= CONTOUR_LUM)
    # tony z rozmytego waloru wewnątrz znaku (gładkie plamy, bez ziarna), kontur z ostrego
    lum = ndimage.gaussian_filter(np.where(body, lum, 0), 7) / np.maximum(ndimage.gaussian_filter(body * 1.0, 7), 1e-3)
    lo, hi, top = np.percentile(lum[body], pct)
    c = np.zeros(fg.shape, int)
    c[fg] = 1
    c[body] = 2
    c[body & (lum > lo)] = 3
    c[body & (lum > hi)] = 4
    c[body & (lum > top)] = 5
    ys, xs = np.nonzero(fg)
    return c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def grid(c: np.ndarray, box: tuple) -> np.ndarray:
    """Zejście do siatki PX z głosowaniem, obrys zewnętrzny, wyśrodkowanie na płótnie W/PX × H/PX."""
    gw, gh = W // PX, H // PX
    k = min((box[0] / PX - 2) / c.shape[1], (box[1] / PX - 2) / c.shape[0])
    tw, th = max(1, round(c.shape[1] * k)), max(1, round(c.shape[0] * k))
    votes = np.stack([np.asarray(Image.fromarray((c == i).astype(np.float32)).resize((tw, th), Image.BOX))
                      for i in range(6)])
    votes[1] *= CONTOUR_W
    out = np.where(votes[0] > 0.5, 0, votes[1:].argmax(0) + 1)
    # kropki szumu: ton otoczony innym tonem
    for y, x in np.argwhere(out > 1):
        nb = out[max(0, y - 1):y + 2, max(0, x - 1):x + 2]
        if (nb == out[y, x]).sum() == 1:
            v = nb[nb > 1]
            out[y, x] = np.bincount(v[v != out[y, x]]).argmax() if (v != out[y, x]).any() else out[y, x]
    g = np.zeros((gh, gw), int)
    # w poziomie środek ciężkości rysunku (nie prostokąt) na osi płótna = osi łuku; w pionie prostokąt
    cx = np.nonzero(out)[1].mean() + 0.5
    oy, ox = (gh - th) // 2, int(np.clip(round(gw / 2 - cx), 1, gw - tw - 1))
    g[oy:oy + th, ox:ox + tw] = out
    edge = ndimage.binary_dilation(g > 0) & (g == 0)
    g[edge] = 1
    return g


def paint(g: np.ndarray, state: str, ready: bool) -> Image.Image:
    im = np.zeros(g.shape + (4,), np.uint8)
    for i, n in enumerate(STATES[state]):
        im[g == i + 1] = rgba(n)
    if ready:
        spark = rgba({"": "bone-shade", "-lit": "bone", "-dim": "flesh-dark"}[state])
        for y, x, r in SPARKS:
            for dy, dx in [(0, 0)] + [(s * j, 0) for s in (-1, 1) for j in range(1, r + 1)] \
                    + [(0, s * j) for s in (-1, 1) for j in range(1, r + 1)]:
                im[y * 2 // PX + dy, x * 2 // PX + dx] = spark
    t = Image.fromarray(im, "RGBA")
    return t.resize((W, H), Image.NEAREST)


SPARKS = [(5, 5, 3), (11, 28, 2), (22, 13, 1), (26, 18, 1), (28, 13, 1)]  # iskry i bąble (y, x, ramię) w siatce 32×36


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, spec in ICONS.items():
        g = grid(classes(*spec), BOX.get(name, BOX[""]))
        for st in STATES:
            paint(g, st, False).save(OUT / f"tab-{name}{st}.png")
            if name == "alembic" and st != "-off":
                paint(g, st, True).save(OUT / f"tab-{name}-ready{st}.png")
        ys, xs = np.nonzero(g)
        print(name, "środek ciężkości x", round((xs.mean() + 0.5) * PX, 1), "znak", (xs.max() - xs.min() + 1) * PX, "×", (ys.max() - ys.min() + 1) * PX, "px, pole", int((g > 0).sum()))


if __name__ == "__main__":
    main()
