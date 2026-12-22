#!/usr/bin/env python3
"""Mały przycisk-strzałka (ArrowButton, 23.12.2026, Grafik, ROBOCZE) – pixel art ×2 (Nearest), tylko tokeny palety.

assets/ui/arrow/arrow_<opakowanie>_<rodzaj>[_hover|_press|_focus|_off].png
  opakowanie: stamp – pieczątka firmowa (schodkowo ścięty kwadrat), seal – pieczęć z laku, ticket – kwitek z perforacją
               stone – kamienna płytka z okrągłą pieczęcią firmową (domyślne; wzorzec art/v3/src/arrow_stone_wzorzec.png,
               barwy dociągnięte do tokenów; grafika gładka ×2, filtr liniowy, lico 90 / 80 / 60)
  rodzaj:     fwd – naprzód (lico 88, klatka 96), back – wstecz (lico 72, klatka 80), small – wstecz w górnym pasku
              (lico 60, klatka 64), ok – jak fwd, ale „OK” zamiast strzałki (próbka, tylko stamp),
              check – jak fwd, ale ptaszek (tylko stone)
Reszta klatki po prawej i u dołu to twardy cień `ink`. Światło z lewej-góry.
Użycie: python3 art/v3/gen_arrow_button.py
"""
import json
import os
import re

import numpy as np
from PIL import Image
from scipy import ndimage

import gen_char_begin as cb

cb.OUT = os.path.join(cb.REPO, "assets/ui/arrow")
STATES = ("", "_hover", "_press", "_focus", "_off")
# rodzaj: (lico, cień, długość strzałki, pół wysokości grotu, pół grubości trzonu) – px grafiki
KINDS = {"fwd": (44, 4, 24, 10, 4), "back": (36, 4, 20, 8, 3), "small": (30, 2, 16, 7, 2), "ok": (44, 4, 0, 0, 0)}
# lico, światło, cień rantu, ramka, znak
RED = {"": ("scab", "blood", "scab-dark", "flesh", "bone"), "_hover": ("blood", "alarm", "scab", "bone-shade", "bone"),
       "_press": ("scab-dark", "scab-deep", "scab", "flesh-dark", "bone-shade"),
       "_off": ("wall-seam", "panel", "void-2", "ash-light", "flesh-dark")}
PAPER = {"": ("bone-shade", "bone", "flesh", "scab", "void"), "_hover": RED[""], "_press": RED["_press"], "_off": RED["_off"]}
WAX_RED = {"": ["scab-deep", "scab-dark", "scab", "scab", "blood", "alarm"],
           "_hover": ["scab-dark", "scab", "blood", "blood", "alarm", "bone-shade"],
           "_press": ["void-deep", "scab-deep", "scab-dark", "scab-dark", "scab", "blood"],
           "_off": ["void-deep", "void-2", "wall-seam", "panel", "panel", "ash-light"]}
WAX_DARK = {"": ["void-deep", "void-2", "panel", "panel", "ash-light", "flesh"], "_hover": WAX_RED[""],
            "_press": WAX_RED["_press"], "_off": WAX_RED["_off"]}
OK = ["..######....###..###", ".########...###.###.", "####..####..######..", "###....###..#####...", "###....###..####....",
      "###....###..####....", "###....###..#####...", "####..####..######..", ".########...###.###.", "..######....###..###"]


def er(m, n=1):
    return ndimage.binary_erosion(m, iterations=n, border_value=0) if n else m


def sign(kind, n, cx, cy):
    """Maska strzałki (albo „OK”) ze środkiem w (cx, cy)."""
    m = np.zeros((n, n), bool)
    _, _, length, half, thick = KINDS[kind]
    if kind == "ok":
        g = np.array([[c == "#" for c in row] for row in OK])
        g = np.insert(np.insert(g, 5, g[5], 0), 5, g[5], 0)  # 12 px wysokości
        y, x = cy - g.shape[0] // 2, cx - g.shape[1] // 2
        m[y:y + g.shape[0], x:x + g.shape[1]] = g
        return m
    a = np.zeros((half * 2, length), bool)
    for i in range(half):
        a[half - 1 - i:half + 1 + i, i] = True
    a[half - thick:half + thick, half:] = True
    if kind == "fwd":
        a = a[:, ::-1]
    m[cy - half:cy + half, cx - length // 2:cx + length // 2] = a
    return m


def base_state(st):
    return "_hover" if st == "_focus" else st


def finish(p, f, st):
    """Obrys: 1 px `void`; fokus – 2 px `bone` na zewnątrz i `void` pod nim."""
    if st == "_focus":
        p.mask(f & ~er(f, 2), "bone")
        p.mask(er(f, 2) & ~er(f, 3), "void")
    else:
        p.mask(f & ~er(f), "void")


def rim(p, f, look):
    e = er(f)
    p.mask(e, look[0])
    p.mask(e & ~np.roll(e, (1, 1), (0, 1)), look[1])
    p.mask(e & ~np.roll(e, (-1, -1), (0, 1)), look[2])


def start(kind, st):
    face, sh = KINDS[kind][:2]
    p = cb.Px(face + sh, face + sh)
    return p, face, sh, (sh // 2 if st == "_press" else 0)


def put(p, m, sh, o):
    """Cień kształtu i samo lico przesunięte o wciśnięcie."""
    p.mask(np.roll(m, (sh, sh), (0, 1)), "ink")
    return np.roll(m, (o, o), (0, 1))


def stamp(kind, st):
    p, a, sh, o = start(kind, st)
    look = (RED if kind in ("fwd", "ok") else PAPER)[base_state(st)]
    yy, xx = np.mgrid[0:p.h, 0:p.w]
    c, r = (a - 1) / 2, a * 0.19  # schodkowe „zaokrąglenie”
    q = np.maximum(np.abs(np.stack([xx, yy]) - c) - (c - r), 0)
    f = put(p, np.hypot(q[0], q[1]) <= r + 0.3, sh, o)
    rim(p, f, look)
    d = 3 if kind == "small" else 4
    p.mask(er(f, d) & ~er(f, d + 1), look[3])
    if kind in ("fwd", "ok") and st != "_off":  # niedobity tusz ramki
        p.mask(er(f, d) & ~er(f, d + 1) & (cb.noise(p.w, p.h, 1.2, 7) > 0.68), look[0])
    s = sign(kind, p.w, a // 2 + o, a // 2 + o)
    if kind in ("fwd", "ok"):
        p.mask(np.roll(s, (1, 1), (0, 1)), "void" if st != "_off" else "void-2")
    p.mask(s, look[4])
    finish(p, f, st)
    return p


def seal(kind, st):
    p, a, sh, o = start(kind, st)
    ramp = (WAX_RED if kind == "fwd" else WAX_DARK)[base_state(st)]
    yy, xx = np.mgrid[0:p.h, 0:p.w]
    c = (a - 1) / 2
    dy, dx = yy - c, xx - c
    d, t = np.hypot(dx, dy), np.arctan2(dy, dx)
    edge = c - 1.3 + 0.9 * np.sin(5 * t + 0.6) + 0.45 * np.sin(3 * t + 2.1) + 0.5 * np.sin(9 * t)  # rozlany lak
    m = d <= edge + 0.3
    f = put(p, m, sh, o)
    disc = d <= a * 0.365
    hgt = cb.dome(m, a * 0.12, a * 0.09) - cb.dome(disc, 1.6, 2.4)  # wałek laku i wciśnięty krążek
    s = sign(kind, p.w, a // 2, a // 2)
    if o:
        hgt, disc, s = (np.roll(v, (o, o), (0, 1)) for v in (hgt, disc, s))
    cb.relief(p, f, hgt, ramp, 0.46, 0.3, 0.3, 5, None)
    p.mask(np.roll(s, (1, 1), (0, 1)), ramp[0])
    p.mask(s, "flesh-dark" if st == "_off" else ("bone-shade" if st in ("", "_press") else "bone"))
    finish(p, f, st)
    return p


def ticket(kind, st):
    p, a, sh, o = start(kind, st)
    look = (RED if kind == "fwd" else PAPER)[base_state(st)]
    fwd = kind == "fwd"
    h = round(a * 0.8 / 2) * 2
    y0, stub = (a - h) // 2, round(a * 0.24)
    yy, xx = np.mgrid[0:p.h, 0:p.w]
    m = p.box(0, y0, a, h)
    m &= ~((xx % 4 == 1) & ((yy == y0) | (yy == y0 + h - 1)))  # ząbki
    cut = stub if fwd else a - 1 - stub  # perforacja: odcinek z tyłu strzałki
    for y in (y0, y0 + h - 1):
        m &= np.hypot(xx - cut, yy - y) > 2.4
    f = put(p, m, sh, o)
    rim(p, f, look)

    def at(b):
        return np.roll(b, (o, o), (0, 1))
    for y in range(y0 + 4, y0 + h - 3, 3):
        p.mask(at(p.box(cut, y, 1, 2)), "void")
    rng, y = np.random.default_rng(12), y0 + 4  # kod kreskowy na odcinku
    x = 3 if fwd else cut + 3
    while y < y0 + h - 5:
        b = int(rng.integers(1, 3))
        p.mask(at(p.box(x, y, stub - 5, b)), look[3] if fwd else look[4])
        y += b + int(rng.integers(1, 3))
    bx = cut + 3 if fwd else 3  # pasek firmowy
    band = {"": "blood", "_hover": "bone-shade"} if fwd else {"": "scab", "_hover": "blood"}
    p.mask(at(p.box(bx, y0 + 3, a - stub - 7, 3)), band.get(base_state(st), look[3]))
    cx = (cut + a) // 2 if fwd else cut // 2
    s = at(sign(kind if fwd else "small", p.w, cx + (0 if fwd else 1), y0 + h // 2 + 2))
    p.mask(s, look[4])
    finish(p, f, st)
    return p


# --- kamień z pieczęcią firmową: grafika GŁADKA (wyjątek od pikselowego UI za zgodą autora), zapis ×2, filtr liniowy
STONE_SRC = os.path.join(cb.REPO, "art/v3/src/arrow_stone_wzorzec.png")  # 3 znaki × (spoczynek, najechanie)
STONE_BOX = 602  # bok kafla w arkuszu
STONE_X, STONE_Y = (166, 946, 1726), (166, 896)
STONE_C, STONE_IN, STONE_OUT = 301, 166, 250  # środek pieczęci, promień pola znaku, promień pieczęci
STONE_COL = {"fwd": 0, "back": 1, "small": 1, "check": 2}
STONE_FACE = {"fwd": (90, 6), "check": (90, 6), "back": (80, 6), "small": (60, 4)}  # lico i cień (px ekranu)
MARK = {"fwd": 1.25, "check": 1.25, "back": 1.25, "small": 1.3}  # powiększenie znaku względem wzorca (czytelność)
# jasność wzorca → token; kamień i (po najechaniu) wnętrze pieczęci w barwie paska UNDEVIL
GREY = [(0, "ink"), (29, "void"), (44, "void-2"), (62, "panel"), (92, "ash-light"), (135, "flesh-dark"), (205, "bone")]
GREY_MAIN = GREY[:3] + [(62, "panel"), (84, "ash-light"), (112, "flesh-dark"), (195, "bone")]  # akcja główna
GREY_HOT = GREY[:3] + [(58, "panel"), (78, "ash-light"), (112, "flesh-dark"), (200, "bone")]
GREY_OFF = [(0, "ink"), (29, "void"), (62, "wall-seam"), (110, "panel"), (205, "ash-light")]
SEAL = [(0, "ink"), (22, "scab-deep"), (34, "scab-dark"), (52, "scab"), (66, "scab"), (195, "bone")]


def tone(lum, ramp):
    xs = [x for x, _ in ramp]
    return np.stack([np.interp(lum, xs, [cb.rgb(t)[c] for _, t in ramp]) for c in range(3)], -1)


def stone_tile(kind, hot):
    """Kafel wzorca jako jasność, z większym znakiem; maska kafla i promień od środka pieczęci."""
    im = Image.open(STONE_SRC).convert("L")
    x, y, n = STONE_X[STONE_COL[kind]], STONE_Y[1 if hot else 0], STONE_BOX
    t = im.crop((x, y, x + n, y + n))
    c, r = STONE_C, STONE_IN
    yy, xx = np.mgrid[0:n, 0:n]
    rad = np.hypot(xx - c, yy - c)
    a = np.asarray(t).astype(float)
    k = MARK[kind]
    w = round(2 * r * k)
    big = np.asarray(t.crop((c - r, c - r, c + r, c + r)).resize((w, w), Image.LANCZOS)).astype(float)
    o = (w - 2 * r) // 2
    mark = big[o:o + 2 * r, o:o + 2 * r]
    flat = float(np.median(a[c - 140:c - 110, c - 30:c + 30]))
    inner = rad[c - r:c + r, c - r:c + r] < r - 3
    # tylko znak z obrysem – pierścień z powiększonego wycinka odpada
    near = ndimage.binary_dilation((mark > 125) & (rad[c - r:c + r, c - r:c + r] < r - 4), iterations=round(8 * k))
    sub = a[c - r:c + r, c - r:c + r]
    sub[inner] = np.where(near, mark, flat)[inner]
    a[c - r:c + r, c - r:c + r] = sub
    return a, rad


def stone_mask():
    """Obrys płytki: kwadrat ze ściętymi rogami (gładki – bez poszarpania z progu jasności)."""
    n, cut = STONE_BOX, 14
    yy, xx = np.mgrid[0:n, 0:n]
    dx, dy = np.minimum(xx, n - 1 - xx), np.minimum(yy, n - 1 - yy)
    return (dx + dy >= cut + 4) & (np.minimum(dx, dy) >= 2)


def stone(kind, st):
    hot = st in ("_hover", "_press", "_focus")
    a, rad = stone_tile(kind, hot)
    if not hot:  # grawer pieczęci mocniejszy – po zmniejszeniu ma być widać pierścienie i gilosz
        band = (rad > STONE_IN) & (rad < STONE_OUT)
        a = np.where(band, 66 + (a - 58) * (2.6 if kind in ("fwd", "check") else 2.1), a)
    col = tone(a, GREY_OFF if st == "_off" else (GREY_HOT if hot else GREY))
    if hot:
        col = np.where((rad < STONE_OUT)[..., None], tone(a, SEAL), col)
    m = stone_mask()
    if st == "_press":
        col *= 0.72
    if st == "_focus":
        col[m & ~ndimage.binary_erosion(m, iterations=18, border_value=0)] = cb.rgb("bone")
    face, sh = (2 * v for v in STONE_FACE[kind])
    n = face + sh
    rgb = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).resize((face, face), Image.LANCZOS)
    al = Image.fromarray((m * 255).astype(np.uint8)).resize((face, face), Image.LANCZOS)
    out = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    out.paste((0, 0, 0, 255), (sh, sh), al)
    top = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    o = sh // 2 if st == "_press" else 0
    top.paste(rgb, (o, o))
    alpha = Image.new("L", (n, n))
    alpha.paste(al, (o, o))
    top.putalpha(alpha)
    return Image.alpha_composite(out, top)


def manifest(names):
    path = os.path.join(cb.REPO, "data/assets.json")
    data = json.load(open(path, encoding="utf-8"))
    keep = [e for e in data["assets"] if not e["id"].startswith("ui_arrow_")]
    for n, w in names.items():
        smooth = {"display_scale": 0.5, "filter": "linear"} if n.startswith("stone") else {}
        keep.append({"id": "ui_arrow_" + n, "file": f"assets/ui/arrow/arrow_{n}.png", "size": [w, w], "scale": 1, "frames": 1,
                     "category": "Interfejs", "status": "placeholder",
                     "source": "art/v3/gen_arrow_button.py (proceduralnie, 23.12.2026 – ROBOCZE)",
                     "note": "Mały przycisk-strzałka (ArrowButton): opakowanie_rodzaj_stan. "
                             + ("Gładka, zapis ×2, filtr liniowy." if smooth else "Pixel art ×2, tokeny."), **smooth})
    data["assets"] = keep
    with open(path, "w", encoding="utf-8") as fh:
        text = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
        # `crops` w jednym wierszu, jak w pliku
        fh.write(re.sub(r'("crops": )(\[(?:[^"{}]*?)\])(?=,?\n      ["}]|\n    })',
                        lambda m: m[1] + json.dumps(json.loads(m[2])), text))


if __name__ == "__main__":
    os.makedirs(cb.OUT, exist_ok=True)
    names = {}
    for kind in STONE_COL:
        for st in STATES:
            im = stone(kind, st)
            im.save(os.path.join(cb.OUT, f"arrow_stone_{kind}{st}.png"))
            names[f"stone_{kind}{st}"] = im.width
    for wrap, fn in (("stamp", stamp), ("seal", seal), ("ticket", ticket)):
        for kind in KINDS:
            if kind == "ok" and wrap != "stamp":
                continue
            for st in STATES:
                p = fn(kind, st)
                p.save(f"arrow_{wrap}_{kind}{st}.png")
                names[f"{wrap}_{kind}{st}"] = p.w * cb.S
    manifest(names)
