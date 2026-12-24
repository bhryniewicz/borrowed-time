#!/usr/bin/env python3
"""Ikony perków na druki wyboru (PerkPickForm) – dokładniejsze niż na kamieniach paska (Grafik, 22.12.2026 – ROBOCZE).

Wejście: gładki arkusz art/v3/src/perk_icons_wzorzec.png (tło-klucz magenta, siatka 4×8, ok. 250 px na ikonę).
Wyjście: assets/ui/perk_pick/icons/perk_pick_icon_<perk>.png – płótno 80×80, piksel 1:1 (gra rysuje ×3, Nearest).
Każda ikona: wycięta bez poświaty klucza, wyrównana optycznie (podobne pole, dłuższy bok ≤ MAX), barwy z rampy swojego
materiału (czerwień / ciepłe / chłodne – sama paleta tokenów, bez zieleni łaski), bez samotnych pikseli, obrys 1 px void.
Woskowej Pieczęci nie ma na arkuszu – rysowana tutaj; Klepsydra z Popiołu = klepsydra z arkusza z popiołem i żarem.
Użycie: python3 art/v3/gen_perk_pick_icons.py
"""
import json
from collections import Counter
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageFilter

from cut_perk_icons import CELLS

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/perk_pick/icons"
CANVAS, MAX, FIELD = 80, 67, 57  # FIELD – pożądany pierwiastek z pola ramki ikony
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"] if len(t["value"]) == 7}
# rampy: (jasność źródła, od której zaczyna się odcień, token)
RED = [(0, "void"), (.13, "scab-deep"), (.19, "scab-dark"), (.26, "scab"), (.42, "blood"), (.62, "alarm")]
WARM = [(0, "void"), (.15, "scab-deep"), (.22, "scab-dark"), (.31, "flesh-dark"), (.50, "flesh"), (.66, "bone-shade"),
        (.82, "bone")]
COOL = [(0, "void"), (.13, "void-2"), (.19, "wall-seam"), (.25, "panel"), (.34, "ash-light"), (.47, "flesh-dark"),
        (.60, "flesh"), (.72, "bone-shade"), (.86, "bone")]


def cut(i):
    a = np.asarray(Image.open(ROOT / "art/v3/src/perk_icons_wzorzec.png").convert("RGB")).astype(float)
    h, w = a.shape[:2]
    a = a[(i // 8) * h // 4:(i // 8 + 1) * h // 4, (i % 8) * w // 8:(i % 8 + 1) * w // 8]
    # udział klucza: magenta = dużo R i B przy małym G
    spill = np.clip((np.minimum(a[..., 0], a[..., 2]) - a[..., 1]) / 255, 0, 1)
    alpha = np.clip(1 - (spill - .12) / .55, 0, 1)
    rgb = a.copy()
    fringe = (alpha < 1)[..., None]
    rgb = np.where(fringe, np.array(TOK["void"], float), rgb)
    im = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA")
    solid = im.getchannel("A").point(lambda v: 255 if v > 128 else 0)
    return im.crop(solid.getbbox())


def fit(im):
    k = min(MAX / max(im.size), FIELD / (im.width * im.height) ** .5 * 1.08)
    size = (max(1, round(im.width * k)), max(1, round(im.height * k)))
    a = np.asarray(im).astype(np.float32)
    pre = np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
    ch = [np.asarray(Image.fromarray(pre[..., c]).resize(size, Image.BOX)) for c in range(4)]
    al = ch[3]
    return np.dstack([c / np.maximum(al, 1) * 255 for c in ch[:3]]), al / 255


def tokens(rgb, gain=1.0):
    r, g, b = [rgb[..., c] / 255 for c in range(3)]
    mx, mn = np.max(rgb, 2) / 255, np.min(rgb, 2) / 255
    sat = (mx - mn) / np.maximum(mx, .01)
    lum = (0.30 * r + 0.55 * g + 0.15 * b) * gain
    red = (sat > .42) & (r > g * 1.55) & (r > b * 1.35) & (mx > .22)
    warm = ~red & (r > b + .035)
    out = np.zeros(rgb.shape, np.uint8)
    for mask, ramp, light in ((red, RED, lum + .10), (warm, WARM, lum), (~red & ~warm, COOL, lum)):
        for start, name in ramp:
            out[mask & (light >= start)] = TOK[name]
    return out


def tidy(px, on):
    """Samotny piksel (żaden sąsiad z ośmiu nie ma jego barwy) dostaje najczęstszą barwę sąsiadów."""
    src = px.copy()
    h, w = on.shape
    for y in range(h):
        for x in range(w):
            if not on[y, x]:
                continue
            near = [tuple(src[j, i]) for j in range(max(0, y - 1), min(h, y + 2))
                    for i in range(max(0, x - 1), min(w, x + 2)) if (j, i) != (y, x) and on[j, i]]
            c = Counter(near)
            if c and c[tuple(src[y, x])] == 0:
                px[y, x] = c.most_common(1)[0][0]
    return px


def finish(px, on, name):
    h, w = on.shape
    img = np.zeros((CANVAS, CANVAS, 4), np.uint8)
    y, x = (CANVAS - h) // 2, (CANVAS - w) // 2
    img[y:y + h, x:x + w][on] = np.dstack([px, np.full(on.shape, 255, np.uint8)])[on]
    full = Image.fromarray(img[..., 3])
    ring = (np.asarray(full.filter(ImageFilter.MaxFilter(3))) > 0) & (img[..., 3] == 0)
    img[ring] = TOK["void"] + (255,)
    Image.fromarray(img, "RGBA").save(OUT / f"perk_pick_icon_{name}.png", optimize=True)


def icon(im, name, gain=1.0, edit=None):
    rgb, al = fit(im)
    on = al > .5
    px = tokens(rgb, gain)
    if edit:
        px = edit(rgb, px)
    finish(tidy(px, on), on, name)


def ash(rgb, px):
    """Piasek → popiół, a w usypanym kopcu żar."""
    r, g, b = [rgb[..., c] for c in range(3)]
    sand = (r > b + 24) & (r < g * 1.45) & (r > 90)
    lum = rgb.mean(2) / 255
    px[sand] = TOK["ash-light"]
    px[sand & (lum < .58)] = TOK["panel"]
    px[sand & (lum > .74)] = TOK["flesh-dark"]
    ys, xs = np.where(sand & (np.arange(rgb.shape[0])[:, None] > rgb.shape[0] * .74))
    for u, v in ((.22, .75), (.40, .35), (.52, .80), (.66, .50), (.82, .85)):  # żarzące się okruchy
        k = np.argmin(np.hypot(xs - np.quantile(xs, u), ys - np.quantile(ys, v)))
        px[ys[k], xs[k]:xs[k] + 2] = TOK["alarm"]
        px[ys[k] - 1, xs[k]] = TOK["blood"]
    return px


def light_arrows(rgb, px):
    """Strzałki wokół klepsydry jaśniejsze – ciemne ginęły na zdjęciu."""
    cool = (np.abs(px - np.array(TOK["ash-light"], int)).sum(2) == 0) | (px == TOK["panel"]).all(2)
    px[cool] = TOK["flesh-dark"]
    return px


def wax():
    """Pieczęć z laku: nierówny brzeg, wyciśnięte koło i krzyż, światło z lewej-góry."""
    s = 8
    n = 66 * s
    yy, xx = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1
    r, t = np.hypot(xx, yy), np.arctan2(yy, xx)
    edge = .92 + .035 * np.sin(5 * t + .6) + .025 * np.sin(8 * t + 2)
    cross = ((np.abs(xx) < .085) & (yy > -.42) & (yy < .44)) | ((np.abs(yy + .10) < .085) & (np.abs(xx) < .30))
    z = np.clip((edge - r) / .16, 0, 1) ** .6
    z -= .55 * (np.clip((.66 - r) / .06 + .5, 0, 1))
    z += .5 * cross
    gy, gx = np.gradient(cv2.GaussianBlur(z, (0, 0), s * .7), 2 / n)
    shade = np.clip(.44 + .05 * (gx + gy), 0, 1)
    px = np.zeros((66, 66, 3), np.uint8)
    pool = lambda m: m.reshape(66, s, 66, s).mean((1, 3))  # noqa: E731
    v, on = pool(shade), pool((r < edge).astype(float)) > .5
    for start, name in ((0, "scab-dark"), (.24, "scab"), (.40, "blood"), (.62, "alarm")):
        px[v >= start] = TOK[name]
    finish(tidy(px, on), on, "wax_seal")


GAIN = {"deep_reserve": 1.12, "longer_queue": 1.2, "masters_workshop": 1.2, "one_stays": 1.25, "scrap_stash": 1.15,
        "steady_hand": 1.3, "pact_of_the_flock": 1.25, "fifth_slot": 1.1, "open_door": 1.05, "careful_hands": 1.2,
        "turned_glass": 1.05, "pact_of_flesh": 1.5}


def main():
    for i, name in enumerate(CELLS):
        if name in ("slow_grains", "turned_glass"):  # klepsydry → zegarki: art/v3/gen_watches.py --perki (24.12.2026)
            continue
        if name:
            icon(cut(i), name, GAIN.get(name, 1.0))
    icon(cut(0), "ash_hourglass", 1.0, ash)
    wax()


if __name__ == "__main__":
    main()
