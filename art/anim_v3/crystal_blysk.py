#!/usr/bin/env python3
"""Taśmy kryształów z pikselowych ikon (art/v3/three/pixelize.py) – Animator, 23.12.2026, ROBOCZE.

Siatka ikony: 32×32 komórki po 4 px pliku; na ekranie ikona ma 96 px, więc komórka = 3 px (jak Krew i Dusze). Wszystko –
ruch kamienia, refleks, iskra, promienie – jest rysowane na tej siatce, w całych komórkach i płaskich tokenach
(alfa 0/255, w grze filtr nearest).
  glint_<id>    4 klatki · 6 fps · pętla [9, 1, 1, 1]: spoczynek (= ikona piksel w piksel) → refleks z lewej-góry →
                refleks na dole-prawej → iskra na krawędzi. Klatka 128×128 = kadr ikony.
  glint_s_<id>  to samo z małego rysunku 12×12 (ikona `_s`): 36×36, komórka 3 px – kryształ na Maszynie w Piwnicy.
  insert_<id>   8 klatek · 12 fps · bez pętli, hit_frame 3 (uderzenie w oprawę): kamień opada z góry → rozbłysk
                z promieniami → stygnie i osiada → spoczynek. Klatka 192×192: kadr ikony + 8 komórek z każdej strony,
                więc na ekranie pudełko = 1,5 × pudełko kamienia (144 px), wspólny środek.
Kontur void zostaje na wierzchu refleksu. Zapisuje taśmy i assets/anim/crystal/crystal.tres.
Poprzednie taśmy: art/anim_v3/src/crystal_przed_pikselem/ (gładsze ikony), art/anim_v3/src/crystal_stare/ (sześciokąt).
Użycie: python3 art/anim_v3/crystal_blysk.py ; potem godot --headless --import
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/anim/crystal"
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"] if len(t["value"]) == 7}
SRC = {
    "garnet": "assets/sprites/v3/cellar/icon_crystal_garnet.png",
    "onyx": "assets/sprites/v3/resources/crystalOnyx.png",
    "opal": "assets/sprites/v3/resources/crystalOpal.png",
    "quartz": "assets/sprites/v3/resources/crystalQuartz.png",
}
N, ZOOM, PAD = 32, 4, 8  # komórki ikony, px pliku na komórkę, zapas taśmy insert (komórki)
NS, ZOOM_S = 12, 3
B = N + 2 * PAD
COOL = ["void-deep", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone"]
RED = ["scab-dark", "scab", "blood", "alarm", "bone-shade", "bone"]
GREEN = ["grace-dark", "grace", "bone"]
# refleks: środek pasa (x + y, komórki) w dwóch klatkach; iskra (x, y) na krawędzi po stronie wyjścia refleksu
SWEEP = {"garnet": (23, 36), "onyx": (24, 38), "opal": (23, 39), "quartz": (25, 39)}
SPARK = {"garnet": (26, 14), "onyx": (24, 11), "opal": (26, 11), "quartz": (24, 11)}
SWEEP_S = {"garnet": (8, 13), "onyx": (8, 13), "opal": (8, 13), "quartz": (9, 14)}
SPARK_S = {"garnet": (8, 4), "onyx": (8, 3), "opal": (9, 3), "quartz": (9, 3)}


def rgba(tok):
    return TOK[tok] + (255,)


def load(cid, small=False):
    p, n = ROOT / SRC[cid], N
    if small:
        p, n = p.with_name(p.stem + "_s.png"), NS
    a = np.asarray(Image.open(p).convert("RGBA"))
    k = a.shape[0] // n
    c = a[::k, ::k].copy()
    assert c.shape == (n, n, 4) and (c.repeat(k, 0).repeat(k, 1) == a).all(), f"{p.name}: ikona poza siatką {n}×{n}"
    return c


def shift(a, mask, steps):
    """Barwy pod maską o `steps` stopni jaśniej na swojej rampie; kontur (void) bez zmian."""
    src = a.copy()
    for ramp in (RED, GREEN, COOL):
        for i, t in enumerate(ramp):
            if t in ("bone-shade", "bone") and ramp is not COOL:
                continue
            a[mask & (src == rgba(t)).all(2)] = rgba(ramp[max(0, min(len(ramp) - 1, i + steps))])
    return a


def star(a, cx, cy, r, void=True):
    """Czteroramienna iskra: ramiona 1 komórki, środek 3×3 od r = 3, końce ciemniejsze; obrys void na jasnym kamieniu."""
    h, w = a.shape[:2]
    y, x = np.mgrid[:h, :w]
    dx, dy = np.abs(x - cx), np.abs(y - cy)
    core = ((dx == 0) & (dy <= r)) | ((dy == 0) & (dx <= r))
    if r >= 3:
        core |= (dx <= 1) & (dy <= 1)
    if void:
        p = np.pad(core, 1)
        a[(p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~core] = rgba("void")
    a[core] = rgba("bone")
    if r >= 2:
        a[core & (np.maximum(dx, dy) == r)] = rgba("bone-shade")


def glint(cid, small=False):
    base = load(cid, small)
    n = base.shape[0]
    y, x = np.mgrid[:n, :n]
    d = x + y
    body = (base[..., 3] > 0) & ~(base == rgba("void")).all(2)
    core, side = (0, 1) if small else (1, 3)                         # pół szerokości pasa i jego poświaty (komórki)
    frames = [base]
    for c in (SWEEP_S if small else SWEEP)[cid]:
        f = base.copy()
        shift(f, body & (np.abs(d - c) <= side), 1)                  # fasety przy pasie o ton jaśniej
        f[body & (np.abs(d - c) <= core)] = rgba("bone")
        if not small:
            shift(f, body & (d == c + side + 1), -1)                 # cień przed pasem – widać go też na bieli
        frames.append(f)
    f = base.copy()
    sx, sy = (SPARK_S if small else SPARK)[cid]
    shift(f, body & (np.abs(x - sx) + np.abs(y - sy) <= (3 if small else 7)), 1)
    star(f, sx, sy, 1 if small else 4, not small)
    frames.append(f)
    return frames


def place(stone, dy=0):
    f = np.zeros((B, B, 4), np.uint8)
    f[PAD + dy:PAD + dy + N, PAD:PAD + N] = stone
    return f


def rays(f, stone_on, r0, r1, wide, tok):
    """Promienie rozbłysku: 8 klinów z przerwą, tylko poza kamieniem."""
    y, x = np.mgrid[:B, :B] - (B - 1) / 2
    r, ang = np.hypot(x, y), np.degrees(np.arctan2(y, x)) % 360
    off = np.abs((ang + 22.5) % 45 - 22.5)
    long = (np.round(ang / 45) % 2 == 0)
    end = np.where(long, r1, r0 + (r1 - r0) * .85)
    w = wide * np.clip((end - r) / np.maximum(end - r0, 1), 0, 1) ** .6
    f[~stone_on & (r >= r0) & (r <= end) & (r * np.sin(np.radians(off)) <= w)] = rgba(tok)


def insert(cid):
    base = load(cid)
    body = (base[..., 3] > 0) & ~(base == rgba("void")).all(2)
    glow = "alarm" if cid == "garnet" else "bone-shade"
    lit = [shift(base.copy(), body, k) for k in range(3)]
    flash = base.copy()
    flash[body] = rgba("bone")
    frames = [place(base, -6), place(lit[1], -4), place(lit[2], -1)]  # opada, tuż nad oprawą
    f = place(flash, 1)                                              # uderzenie: biały kamień wciśnięty o komórkę
    rays(f, f[..., 3] > 0, 12, 23.5, 1.4, "bone")
    frames.append(f)
    f = place(lit[2], 1)
    rays(f, f[..., 3] > 0, 18, 24, 1.0, glow)
    frames.append(f)
    f = place(lit[1], -1)                                            # odbicie
    for sx, sy, r in ((5, 11, 1), (42, 9, 2), (7, 38, 2), (41, 36, 1)):
        star(f, sx, sy, r, False)
    frames.append(f)
    f = place(base)
    star(f, SPARK[cid][0] + PAD, SPARK[cid][1] + PAD, 3)
    frames.append(f)
    frames.append(place(base))
    return frames


def strip(frames, path, zoom):
    im = Image.fromarray(np.hstack(frames))
    ok = {rgba(t) for t in TOK} | {(0, 0, 0, 0)}
    assert {c for _, c in im.getcolors(99999)} <= ok, f"{path.name}: barwa spoza palety"
    im.resize((im.width * zoom, im.height * zoom), Image.NEAREST).save(path, optimize=True)


def tres(anims):
    n = sum(a["n"] for a in anims)
    o = [f'[gd_resource type="SpriteFrames" load_steps={n + len(anims) + 1} format=3]', ""]
    for i, a in enumerate(anims, 1):
        o.append(f'[ext_resource type="Texture2D" path="res://assets/anim/crystal/{a["file"]}" id="{i}"]')
    o.append("")
    k, body = 0, []
    for i, a in enumerate(anims, 1):
        fr = []
        for j in range(a["n"]):
            k += 1
            o += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_{k}"]', f'atlas = ExtResource("{i}")',
                  f'region = Rect2({j * a["px"]}, 0, {a["px"]}, {a["px"]})', "filter_clip = true", ""]
            fr.append(f'{{\n"duration": {float(a["dur"][j])},\n"texture": SubResource("AtlasTexture_{k}")\n}}')
        body.append('{\n"frames": [' + ", ".join(fr) + f'],\n"loop": {str(a["loop"]).lower()},\n"name": &"{a["name"]}",\n'
                    f'"speed": {float(a["fps"])}\n}}')
    o += ["[resource]", "animations = [" + ", ".join(body) + "]", "metadata/hit_frame = {"]
    o.append(",\n".join(f'"{a["name"]}": {a["hit"]}' for a in anims if a["hit"] is not None))
    o += ["}", ""]
    (OUT / "crystal.tres").write_text("\n".join(o))


def main():
    anims = []
    for kind, make, n, zoom, dur, fps, loop, hit in (
            ("glint", glint, N, ZOOM, [9, 1, 1, 1], 6, True, None),
            ("glint_s", lambda c: glint(c, True), NS, ZOOM_S, [9, 1, 1, 1], 6, True, None),
            ("insert", insert, B, ZOOM, [1] * 8, 12, False, 3)):
        for cid in SRC:
            fr, file = make(cid), f"crystal_{kind}_{cid}.png"
            strip(fr, OUT / file, zoom)
            anims.append({"file": file, "name": f"{kind}_{cid}", "n": len(fr), "px": n * zoom, "dur": dur, "fps": fps,
                          "loop": loop, "hit": hit})
    tres(anims)


if __name__ == "__main__":
    main()
