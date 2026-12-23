#!/usr/bin/env python3
"""Pikselizacja renderów z three.js: ikony w kresce Krwi i Dusz (autor 23.12.2026: „trochę bardziej pikselowe”).

Dwa kroki, bo samo zmniejszenie renderu daje na 20 komórkach mydło:
  1) szkic:   python3 pixelize.py szkic <surowe> <katalog na mapy> [--only=anvil,quartz]
     Bryła z renderu na małej siatce: każda ścianka dostaje JEDEN ton (mediana jej jasności w renderze), komórka bierze
     ściankę, która zajmuje w niej najwięcej miejsca; krew i trzonek rozpoznane po barwie. Zapis: mapa znaków <id>.txt.
  2) gotowe:  python3 pixelize.py gotowe <wyjscie>      # mapy z pixel_maps/ (szkic poprawiony ręcznie) → PNG
     python3 pixelize.py gra                            # to samo prosto do assets/ (lista GAME)
Mapa: jeden znak = jedna komórka, `.` = tło, legenda KEYS (tokeny palety). Obrys `void` 1 komórka dokłada skrypt,
więc w mapie jest sama bryła – jak w art/v3/gen_symbols_pixel.py.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import finish_crystals as fc

HERE = Path(__file__).resolve().parent
MAPS = HERE / "pixel_maps"
KEYS = {"V": "void", "X": "void-deep", "v": "void-2", "W": "wall-seam", "A": "panel", "a": "ash-light", "f": "flesh-dark",
        "F": "flesh", "b": "bone-shade", "B": "bone", "R": "alarm", "r": "blood", "D": "scab", "S": "scab-dark",
        "G": "grace", "g": "grace-dark", "1": fc.VIOLET[0], "2": fc.VIOLET[1], "3": fc.VIOLET[2], "4": fc.VIOLET[3]}
# szkic: dłuższy bok bryły w komórkach, rampa od ciemnego, percentyle progów
DRAFT = {"anvil": (20, "AafFbB"), "pile": (20, "AafFbB"), "cross": (20, "AafFbB"),
         "quartz": (30, "aFbB"), "garnet": (28, "SDrR"), "onyx": (29, "XvAafFbB"), "opal": (28, "afFbB"),
         "amethyst": (29, "A1234B")}
A = "assets/"
# plik w grze: mapa, płótno w komórkach (szer., wys.), piksel; komórka licznika 3 px = jak Krew i Dusze
GAME = {A + "ui/side_panel/v6/cur/cur-slots.png": ("anvil", 22, 20, 3)}
for _s, _f in {"quartz": "resources/crystalQuartz", "garnet": "cellar/icon_crystal_garnet", "onyx": "resources/crystalOnyx",
               "opal": "resources/crystalOpal"}.items():
    GAME[A + f"sprites/v3/{_f}.png"] = (_s, 32, 32, 4)  # 96 px na ekranie = komórka 3 px
    GAME[A + f"sprites/v3/{_f}_s.png"] = (_s + "_s", 12, 12, 1)  # kadry < 40 px (pole `small` wpisu)
for _s in ("quartz", "garnet"):
    GAME[A + f"ui/shop/item_{_s}.png"] = (_s, 32, 32, 3)
PARTS = ("anvil", "pile", "cross")


def cells(a, box, n):
    """Wycina kwadrat na n komórek boku bryły; zwraca (n, n, k*k, ...) próbek."""
    k = 16
    side = max(box[2] - box[0], box[3] - box[1])
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    t = (np.arange(n * k) + .5) / (n * k) - .5
    xs = np.clip((cx + t * side).astype(int), 0, a.shape[1] - 1)
    ys = np.clip((cy + t * side).astype(int), 0, a.shape[0] - 1)
    s = a[ys][:, xs]
    return s.reshape(n, k, n, k, -1).swapaxes(1, 2).reshape(n, n, k * k, -1)


def mode(v):
    u, c = np.unique(v, return_counts=True)
    return u[c.argmax()], c.max()


def draft(raw, sid):
    n, ramp = DRAFT[sid]
    f, ink = fc.load(raw, sid)
    m = ink.shape[0]
    c = fc.beauty(f, (.44, 1.42, 1.3, 0) if sid in PARTS else fc.LOOK[sid])
    c = np.dstack([np.asarray(Image.fromarray(c[..., i].astype(np.float32)).resize((m, m), Image.BICUBIC)) for i in range(3)])
    on = ink[..., 3] > 0
    box = fc.bbox(ink)
    lum = (c @ np.array([.4, .45, .15])).astype(np.float32)
    if sid in PARTS:  # bryła rzeźbiona: światło z lewej-góry po wygładzonej normalnej, bez rdzy i wżerów
        nx, ny = (fc.blur(ink[..., i].astype(np.float32) / 127.5 - 1, m / 160) for i in (0, 1))
        nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1))
        lum = np.clip(-.5 * nx + .75 * ny + .3 * nz, 0, 1)
        key = (np.clip(lum * 24, 0, 23)).astype(np.int64)
        red = on & (c[..., 0] - np.maximum(c[..., 1], c[..., 2]) > .3)
    elif sid == "opal":
        key = (fc.blur(lum, m / 60) * 24).astype(np.int64)
        red = None
    else:  # szlif: numer ścianki = jej normalna + numer bryły
        q = ink.astype(np.int64)
        key = q[..., 0] << 16 | q[..., 1] << 8 | q[..., 2]
        red = None
    uniq, inv = np.unique(key[on], return_inverse=True)
    tone = np.array([np.median(v) for v in np.split(lum[on][inv.argsort(kind="stable")], np.cumsum(np.bincount(inv))[:-1])])
    lab = np.full(on.shape, -1, np.int64)
    lab[on] = inv
    L = cells(lab, box, n)[..., 0]
    C = cells(red.astype(np.int64), box, n)[..., 0] if red is not None else None
    area = np.bincount(inv)
    order = tone.argsort()
    cut = np.cumsum(area[order]) / area.sum()
    level = np.zeros(len(tone), int)
    level[order] = np.minimum((cut * len(ramp)).astype(int), len(ramp) - 1)
    rows = []
    for y in range(n):
        s = ""
        for x in range(n):
            v = L[y, x]
            if (v >= 0).mean() < .5:
                s += "."
            elif C is not None and C[y, x].mean() > .45:
                s += "r"
            else:
                s += ramp[level[mode(v[v >= 0])[0]]]
        rows.append(s)
    return rows


def paint(rows, w, h, px):
    """Mapa → obraz w×h komórek z obrysem void, piksel ×px, bryła wyśrodkowana."""
    n = max(map(len, rows))
    a = np.zeros((len(rows), n, 4), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in KEYS:
                t = KEYS[ch]
                a[y, x] = (*(fc.TOK[t] if isinstance(t, str) else t), 255)
    ys, xs = np.where(a[..., 3] > 0)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    H, W = a.shape[:2]
    assert H + 2 <= h and W + 2 <= w, f"bryła {W}x{H} nie mieści się z obrysem w {w}x{h}"
    out = np.zeros((h, w, 4), np.uint8)
    y, x = (h - H + 1) // 2, (w - W) // 2
    out[y:y + H, x:x + W] = a
    on = out[..., 3] > 0
    p = np.pad(on, 1)
    near = np.zeros_like(on)
    for dy in range(3):  # obrys z rogami, jak Krew i Dusze
        for dx in range(3):
            near |= p[dy:dy + h, dx:dx + w]
    out[near & ~on] = (*fc.TOK["void"], 255)
    return Image.fromarray(out).resize((w * px, h * px), Image.NEAREST)


def read(name):
    return (MAPS / f"{name}.txt").read_text().strip("\n").split("\n")


def lonely(rows):
    """Samotne komórki (żaden z 8 sąsiadów nie ma tego tonu) – szum; błysk `B` wolno."""
    n = max(map(len, rows))
    g = ["." * (n + 2)] + [f".{r:.<{n}}." for r in rows] + ["." * (n + 2)]
    return [(y - 1, x - 1) for y in range(1, len(g) - 1) for x in range(1, n + 1) if g[y][x] not in ".B"
            and sum(g[y + i][x + j] == g[y][x] for i in (-1, 0, 1) for j in (-1, 0, 1)) == 1]


def tidy(rows):
    """Samotna komórka przejmuje ton większości sąsiadów (bez błysku)."""
    g = [list(r) for r in rows]
    for y, x in lonely(rows):
        near = [rows[j][i] for j in range(max(0, y - 1), min(len(rows), y + 2)) for i in range(max(0, x - 1), min(len(rows[j]), x + 2))
                if (j, i) != (y, x) and rows[j][i] not in ".B"]
        if near:
            g[y][x] = max(sorted(set(near)), key=near.count)
    return ["".join(r) for r in g]


def main():
    o = dict(a[2:].split("=") for a in sys.argv if a.startswith("--"))
    if sys.argv[1] == "szkic":
        raw, out = Path(sys.argv[2]), Path(sys.argv[3])
        out.mkdir(parents=True, exist_ok=True)
        for sid in o.get("only", ",".join(DRAFT)).split(","):
            if (raw / f"{sid}.f32").exists():
                (out / f"{sid}.txt").write_text("\n".join(tidy(draft(raw, sid))) + "\n")
                print(sid)
        return
    if sys.argv[1] == "gotowe":
        out = Path(sys.argv[2])
        out.mkdir(parents=True, exist_ok=True)
        for name in sorted(p.stem for p in MAPS.glob("*.txt")):
            w, h, px = (22, 20, 3) if name in PARTS else (12, 12, 1) if name.endswith("_s") else (32, 32, 4)
            paint(read(name), w, h, px).save(out / f"{name}.png", optimize=True)
    elif sys.argv[1] == "gra":
        for file, (name, w, h, px) in GAME.items():
            paint(read(name), w, h, px).save(fc.ROOT / file, optimize=True)
            print(file)


if __name__ == "__main__":
    main()
