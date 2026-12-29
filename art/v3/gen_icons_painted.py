#!/usr/bin/env python3
"""Dokładne ikony (27.12.2026, autor: „odejdziemy od pikselowych ikonek… jak kryształy i perki”). Jeden przepis dla
wszystkich grup: podmalówka z three.js (art/v3/three/icons_painted/<grupa>.js) → pędzel → rysunek w pikselu 1:1.

Wykończenie jak ikony perków i kryształów: tokeny palety w rampie materiału (złoto z półtonami), światło z lewej-góry, kreska tuszu
między częściami, obrys `void` 1 px, alfa 0/255, bez samotnych pikseli. Ten sam kształt co stara ikona, tylko
w siatce 1 px zamiast 3 px – dzięki tokenom działa też art/anim_v3/reels_symbole.py (taśmy spoczynku).

Użycie (z katalogu repo; THREE_DIR = katalog pakietu three 0.170–0.188):
  python3 art/v3/gen_icons_painted.py <grupa> <roboczy>                 # render + pliki i plansza przed/po w <roboczy>
  python3 art/v3/gen_icons_painted.py <grupa> <roboczy> --bez-renderu   # samo malowanie z gotowych podmalówek
  … --tylko=coin,soul      wybrane podmalówki
  … --gra                  także podmiana plików w assets/ (potem import Godota)
Zadania grupy: art/v3/three/icons_painted/<grupa>.json – lista
  {"icon": "coin", "file": "assets/…png", "canvas": [84, 84], "box": [57, 57], "at": [0, 0], "ink": 1.0, "gain": 1.0,
   "ramps": {"gold": "grey"}, "strike": false,
   "glow": [[2, "volt", 255], …]}
  box = największy wymiar rysunku RAZEM z obrysem; at = przesunięcie środka; ink = waga kreski (0 = bez, przy ≤ 26 px ok. 0.5);
  gain = jaśniej / ciemniej; ramps = podmiana rampy (stan `_none`: szarość); strike = ukośna kreska „brak”; glow = poświata za obrysem: kolejne pasy [px, token, alfa]
  (jedyny wyjątek od alfy 0/255).
"""
import json
import os
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

from gen_perk_pick_icons import ROOT, TOK, tidy

SRC = ROOT / "art/v3/three/icons_painted"
NAMES = ["ink", "gold", "dark", "steel", "bone", "red", "green", "cloth", "paper", "wood", "grey", "glass"]  # = RAMP w kit.js
# rampa: (jasność 0..1, od której zaczyna się ton, token); „a+b” = półton między dwoma tokenami (tylko złoto i green_mix)
RAMPS = {
    "ink": [(0, "void")],
    "gold": [(0, "scab-dark"), (.08, "gold-dark"), (.32, "gold-dark+gold"), (.52, "gold"), (.80, "gold+bone"), (.95, "bone")],
    "dark": [(0, "void"), (.62, "scab-deep"), (.86, "gold-dark")],
    "steel": [(0, "void-2"), (.14, "panel"), (.30, "ash-light"), (.48, "flesh-dark"), (.66, "flesh"), (.80, "bone-shade"), (.93, "bone")],
    "bone": [(0, "scab-dark"), (.14, "flesh-dark"), (.36, "flesh"), (.56, "bone-shade"), (.76, "bone")],
    "red": [(0, "scab-deep"), (.14, "scab-dark"), (.28, "scab"), (.48, "blood"), (.80, "alarm"), (.96, "bone-shade")],
    "volt": [(0, "void-2"), (.12, "volt-dark"), (.46, "volt-dark+volt"), (.62, "volt"), (.94, "volt+bone")],  # przez "ramps": {"red": "volt"}
    "green": [(0, "panel"), (.20, "grace-dark"), (.50, "grace"), (.93, "bone-shade")],
    # bogatsza zieleń (półtony) – przez "ramps": {"green": "green_mix"}, tylko dla ikon BEZ taśm reels_symbole.py
    "green_mix": [(0, "panel"), (.12, "grace-dark"), (.34, "grace-dark+grace"), (.52, "grace"), (.80, "grace+bone"), (.95, "bone")],
    "cloth": [(0, "scab-dark"), (.20, "flesh-dark"), (.46, "flesh"), (.76, "bone-shade")],
    "paper": [(0, "flesh-dark"), (.24, "flesh"), (.42, "bone-shade"), (.62, "bone")],
    "wood": [(0, "scab-deep"), (.24, "scab-dark"), (.52, "flesh-dark"), (.86, "flesh")],
    "grey": [(0, "void"), (.16, "wall-seam"), (.34, "panel"), (.62, "ash-light"), (.92, "flesh-dark")],
    # czarna tkanina z chłodnym światłem i głęboka czerń (kaptur ładunku) – przez "ramps": {"grey": "cloak", "ink": "pit"}
    "cloak": [(0, "void-deep"), (.12, "void"), (.28, "void-2"), (.46, "wall-seam"), (.60, "panel"), (.72, "ash-light")],
    "pit": [(0, "ink")],
    # skóra demona i mózg (zaklęcia do odblokowania) – przez "ramps": {"cloth": "hide"} / {"cloth": "brain"}
    "hide": [(0, "scab-deep"), (.24, "scab-dark"), (.50, "scab"), (.84, "blood"), (.97, "flesh")],
    "brain": [(0, "scab-deep"), (.16, "scab"), (.34, "scab+flesh"), (.62, "flesh"), (.88, "bone-shade")],
    "glass": [(0, "void-2"), (.30, "panel"), (.60, "ash-light"), (.88, "bone-shade")],
}
SS = 12  # podpikseli na piksel ikony


def color(name):
    return np.mean([TOK[n] for n in name.split("+")], 0).round().astype(np.uint8)


def kuwahara(v, on, r):
    """Pędzel: z 4 ćwiartek okna bierze średnią tej najspokojniejszej (tylko wnętrze maski)."""
    n = r + 1
    w = on.astype(np.float32)
    best, out = np.full(v.shape, 1e9, np.float32), v.copy()
    for ax in (0, r):
        for ay in (0, r):
            f = lambda a: cv2.boxFilter(a, -1, (n, n), anchor=(ax, ay), normalize=False, borderType=cv2.BORDER_CONSTANT)  # noqa: E731,B023
            c = np.maximum(f(w), 1e-3)
            m, s = f(v * w) / c, f(v * v * w) / c
            var = s - m * m + (f(w) < n * n * .25) * 10
            out, best = np.where(var < best, m, out), np.minimum(var, best)
    return out


def load(raw, name):
    lum = np.asarray(Image.open(raw / f"{name}_lum.png").convert("RGBA")).astype(np.float32) / 255
    ids = np.asarray(Image.open(raw / f"{name}_id.png").convert("RGBA")).astype(int)
    on = ids[..., 3] > 127
    ys, xs = np.where(on)
    box = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return lum[..., 0][box], np.round(ids[..., 0] / 8).astype(int)[box], np.round(ids[..., 1] / 8).astype(int)[box], on[box]


def finish(raw, job):
    lum, ramp, part, on = load(raw, job["icon"])
    bw, bh = [v - 2 for v in job["box"]]  # miejsce na obrys
    k = min(bw / on.shape[1], bh / on.shape[0])
    w, h = max(1, round(on.shape[1] * k)), max(1, round(on.shape[0] * k))
    size = (w * SS, h * SS)
    near = lambda a: cv2.resize(a.astype(np.uint8), size, interpolation=cv2.INTER_NEAREST)  # noqa: E731
    ramp, part, on = near(ramp), near(part), near(on) > 0
    lum = cv2.resize(lum, size, interpolation=cv2.INTER_LINEAR)
    for i in np.unique(ramp[on]):  # pełny zakres tonów w każdym materiale
        m = on & (ramp == i)
        lo, hi = np.percentile(lum[m], (1, 99))
        lum[m] = (lum[m] - lo) / (hi - lo) if hi - lo > .06 else .6
    lum = np.clip(kuwahara(np.clip(lum, 0, 1), on, SS), 0, 1)
    pool = lambda a: a.astype(np.float32).reshape(h, SS, w, SS).mean((1, 3))  # noqa: E731
    line = np.zeros(on.shape, bool)  # kreska na granicy części
    line[:, 1:] |= (part[:, 1:] != part[:, :-1]) & on[:, 1:] & on[:, :-1]
    line[1:] |= (part[1:] != part[:-1]) & on[1:] & on[:-1]
    ink = float(job.get("ink", 1.0))
    if ink > 0:
        line = cv2.dilate(line.astype(np.uint8), np.ones((max(1, round(SS * .8 * ink)),) * 2, np.uint8)) > 0
    solid = pool(on) > .5
    swap = job.get("ramps", {})
    cover = np.stack([pool(on & (ramp == i)) for i in range(len(NAMES))])
    pick = cover.argmax(0)
    px = np.zeros((h, w, 3), np.uint8)
    for i in np.unique(pick[solid]):
        t = pool(np.where(ramp == i, lum, 0) * on) / np.maximum(cover[i], 1e-3) * float(job.get("gain", 1.0))
        name = NAMES[i]
        for start, tok in RAMPS[swap.get(name, name)]:
            px[(pick == i) & (t >= start)] = color(tok)
    px = tidy(px, solid)
    if ink > 0:
        px[solid & (pool(line & on) > .5)] = TOK["void"]
    W, H = job["canvas"]
    img = np.zeros((H, W, 4), np.uint8)
    ax, ay = job.get("at", [0, 0])
    x, y = (W - w) // 2 + ax, (H - h) // 2 + ay
    img[y:y + h, x:x + w][solid] = np.dstack([px, np.full((h, w), 255, np.uint8)])[solid]
    if job.get("strike"):
        d = Image.new("L", (W, H), 0)
        t = max(1, round(max(w, h) / 14))
        ImageDraw.Draw(d).line([(x, y + h - 1), (x + w - 1, y)], fill=255, width=t)
        s = np.asarray(d) > 127
        img[cv2.dilate(s.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0] = (*TOK["void"], 255)
        img[s] = (*TOK["flesh"], 255)
    a = (img[..., 3] > 0).astype(np.uint8)
    img[(cv2.dilate(a, np.ones((3, 3), np.uint8)) > 0) & (a == 0)] = (*TOK["void"], 255)
    out, r = cv2.distanceTransform((img[..., 3] == 0).astype(np.uint8), cv2.DIST_L2, 5), 0
    for px_w, tok, alpha in job.get("glow", []):
        img[(out > r) & (out <= r + px_w)] = (*TOK[tok], alpha)
        r += px_w
    return Image.fromarray(img, "RGBA")


def board(rows, path):
    """Plansza: przed | po w powiększeniu ×k (Nearest) i w skali 1:1 na kamieniu."""
    cw, ch = 300, 330
    im = Image.new("RGB", (cw * 2 + 170, ch * len(rows)), TOK["wall-seam"])
    d = ImageDraw.Draw(im)
    for i, (label, old, new) in enumerate(rows):
        for j, a in enumerate((old, new)):
            if a is None:
                continue
            k = max(1, min(290 // a.width, 290 // a.height))
            b = a.resize((a.width * k, a.height * k), Image.NEAREST)
            im.paste(b, (j * cw + (cw - b.width) // 2, i * ch + (300 - b.height) // 2), b)
            im.paste(a, (cw * 2 + 20, i * ch + 20 + j * 140), a)
        d.text((8, i * ch + 308), f"{label}   PRZED | PO | 1:1", fill=TOK["bone"])
    im.save(path)
    print(path)


def three_dir():
    if os.environ.get("THREE_DIR"):
        return os.environ["THREE_DIR"]
    sys.exit("ustaw THREE_DIR = <…>/node_modules/three")


def main():
    pos = [a for a in sys.argv[1:] if not a.startswith("--")]
    opt = dict((a[2:].split("=", 1) + [""])[:2] for a in sys.argv[1:] if a.startswith("--"))
    if len(pos) != 2 or set(opt) - {"tylko", "gra", "bez-renderu"}:
        sys.exit(__doc__)
    group, out = pos[0], Path(pos[1]).resolve()
    jobs = json.loads((SRC / f"{group}.json").read_text())
    only = set(opt["tylko"].split(",")) if opt.get("tylko") else {j["icon"] for j in jobs}
    raw = out / "raw"
    if "bez-renderu" not in opt:
        subprocess.run(["node", str(SRC / "render.mjs"), group, str(raw), ",".join(sorted(only))], check=True,
                       env={**os.environ, "THREE_DIR": three_dir()})
    rows, before = [], out / "przed"
    before.mkdir(parents=True, exist_ok=True)
    for j in jobs:
        if j["icon"] not in only:
            continue
        name, game = Path(j["file"]).name, ROOT / j["file"]
        keep = before / name  # stara wersja zapamiętana przy pierwszym uruchomieniu
        if game.exists() and not keep.exists():
            keep.write_bytes(game.read_bytes())
        im = finish(raw, j)
        im.save(out / name, optimize=True)
        if "gra" in opt:
            im.save(game, optimize=True)
        rows.append((name, Image.open(keep).convert("RGBA") if keep.exists() else None, im))
    board(rows, out / f"{group}.png")


if __name__ == "__main__":
    main()
