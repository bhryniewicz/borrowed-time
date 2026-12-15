#!/usr/bin/env python3
"""Ikony prawego panelu v5 w pełnej jakości – z `ikony-podglad.png` (paczka autora `pakiet 2`, 30.11.2026).

Podgląd ma ikony ×4 z prawdziwym detalem (antyaliasing, wiele odcieni) na tle `void` (#1b1a1d). Wycinamy je po
kolumnach, zdejmujemy tło (alfa z odległości od tła + odmieszanie koloru), skalujemy do rozmiaru ekranu (Lanczos)
i zapisujemy jako ilustracje v3 (w manifeście `filter: "linear"` – poza limitem 21 tokenów, CLAUDE.md).
Kategorie mają też wersję `-alert` (czerwona rampa scab → blood → alarm, stan „wymaga uwagi”); korona w podglądzie
jest już w alarmie, więc jej zwykła wersja to odbarwiony kamień bez poświaty.

Wynik: assets/ui/side_panel/v5/icons_hd/*.png
Użycie: python3 art/v3/gen_side_panel_v5_icons.py
"""
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "art/v3/src/side-panel-v5-ikony-podglad.png")
OUT = os.path.join(ROOT, "assets/ui/side_panel/v5/icons_hd")

T = {}
for _t in json.load(open(os.path.join(ROOT, "docs/grafika/tokens.json")))["color"]["tokens"]:
    _v = str(_t.get("value", ""))
    if _v.startswith("#") and len(_v) == 7:
        T[_t["name"]] = tuple(int(_v[i:i + 2], 16) for i in (1, 3, 5))

# kolejność ikon w podglądzie (od lewej)
ORDER = ["backroom-lantern", "blood", "build-hammer", "crown", "demon-skull", "helpers-hood", "hourglass",
         "machine-gear", "schematics-scroll", "scrap-gear", "soul"]
CATS = {"backroom-lantern", "build-hammer", "crown", "demon-skull", "helpers-hood", "machine-gear",
        "schematics-scroll"}
## skala źródło → ekran 1080 (zmierzona na referencji – ikony w podglądzie nie mają jednej skali)
SCALE = 0.37  # kategorie – rozmiar jak w referencji przy wysokości 1080
SCALE_CUR = 0.28  # waluty
SCALE_HOURGLASS = 0.47  # klepsydra większa – wypełnia niszę jak w referencji
MAX_CAT_H = 100  # wnęka ok. 110 px
THRESH = 5  # różnica od tła uznawana za tło
SOFT = 22  # pas przejścia alfy


def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def cut_boxes(im, bg):
    px = im.load()
    w, h = im.size

    def fg(c):
        return max(abs(c[i] - bg[i]) for i in range(3)) > THRESH

    cols = [any(fg(px[x, y]) for y in range(h)) for x in range(w)]
    runs, s = [], None
    for x, c in enumerate(cols + [False]):
        if c and s is None:
            s = x
        if not c and s is not None:
            if x - s >= 4:
                runs.append((s, x))
            s = None
    boxes = []
    for a, b in runs:
        ys = [y for y in range(h) if any(fg(px[x, y]) for x in range(a, b))]
        boxes.append((a, ys[0], b, ys[-1] + 1))
    return boxes


def matte(crop, bg):
    """Alfa z odległości od tła, kolor odmieszany od tła (krawędzie bez ciemnej obwódki na innym tle)."""
    out = Image.new("RGBA", crop.size)
    o = out.load()
    p = crop.load()
    for y in range(crop.height):
        for x in range(crop.width):
            c = p[x, y]
            d = max(abs(c[i] - bg[i]) for i in range(3))
            a = min(1.0, max(0.0, (d - THRESH) / SOFT))
            if a <= 0.0:
                o[x, y] = (0, 0, 0, 0)
                continue
            rgb = tuple(int(min(255, max(0, round(bg[i] + (c[i] - bg[i]) / a)))) for i in range(3))
            o[x, y] = rgb + (int(round(a * 255)),)
    return out


def recolor(im, fn):
    out = im.copy()
    o = out.load()
    for y in range(im.height):
        for x in range(im.width):
            c = o[x, y]
            if c[3]:
                o[x, y] = fn(c[:3]) + (c[3],)
    return out


def ramp_color(stops, t):
    t = min(1.0, max(0.0, t))
    k = t * (len(stops) - 1)
    i = min(len(stops) - 2, int(k))
    f = k - i
    return tuple(int(round(stops[i][j] + (stops[i + 1][j] - stops[i][j]) * f)) for j in range(3))


RED = [T["ink"], T["scab-deep"], T["scab"], T["blood"], T["alarm"]]
STONE = [T["ink"], T["void-2"], T["panel"], T["ash-light"], (0x6a, 0x69, 0x79)]


def to_red(c):
    """Stan „wymaga uwagi”: pół na pół oryginał i czerwona rampa – ciemny korpus z czerwonym połyskiem."""
    r = ramp_color(RED, lum(c) / 120.0)
    return tuple(int(round(c[i] * 0.45 + r[i] * 0.55)) for i in range(3))


def to_stone(c):
    return ramp_color(STONE, lum(c) / 95.0)


def crown_plain(im):
    """Korona bez czerwieni: poświata (czerwona, ciemna) znika, korpus w kamieniu."""
    out = im.copy()
    o = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = o[x, y]
            if not a:
                continue
            red = r - max(g, b)
            if red > 6 and (a < 235 or lum((r, g, b)) < 75):  # poświata (czerwona, ciemna) – znika
                o[x, y] = (0, 0, 0, 0)
            else:
                o[x, y] = to_stone((r, g, b)) + (a,)
    return out


def scaled(im, s, max_h=None):
    w, h = im.size
    if max_h and h * s > max_h:
        s = max_h / h
    return im.resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS)


def main():
    src = Image.open(SRC).convert("RGB")
    bg = src.getpixel((5, src.height - 5))
    boxes = cut_boxes(src, bg)
    assert len(boxes) == len(ORDER), "%d wycinków, oczekiwane %d" % (len(boxes), len(ORDER))
    os.makedirs(OUT, exist_ok=True)
    for name, (x0, y0, x1, y1) in zip(ORDER, boxes):
        m = matte(src.crop((x0 - 2, y0 - 2, x1 + 2, y1 + 2)), bg)
        if name == "hourglass":
            scaled(m, SCALE_HOURGLASS).save(os.path.join(OUT, name + ".png"))
            continue
        if name not in CATS:
            scaled(m, SCALE_CUR).save(os.path.join(OUT, name + ".png"))
            continue
        plain = crown_plain(m) if name == "crown" else m
        alert = m if name == "crown" else recolor(m, to_red)
        scaled(plain, SCALE, MAX_CAT_H).save(os.path.join(OUT, name + ".png"))
        scaled(alert, SCALE, MAX_CAT_H).save(os.path.join(OUT, name + "-alert.png"))
    print("ok", OUT)


if __name__ == "__main__":
    main()
