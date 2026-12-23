#!/usr/bin/env python3
"""Taśmy kryształów z zatwierdzonych ikon (autor 23.12.2026: „te wersje, które ci wysłałem”) – Animator, 23.12.2026.

Ikony: Kwarc, Granat, Onyks, Opal z art/v3/gen_crystal_icons.py (kopia: art/v3/src/crystals_przed_pikselem/), Ametyst
z art/v3/gen_crystal_amethyst.py. Siatka 64×64, piksel ×2.
  glint_<id>    4 klatki · 6 fps · pętla [REST, 1, 1, 1] – mienienie co 4–5 s, przerwa REST osobna dla każdego kamienia,
                więc kamienie obok siebie same się rozjeżdżają: spoczynek (= ikona piksel w piksel) → refleks
                z lewej-góry → refleks na dole-prawej → iskra na krawędzi. Klatka 128×128 = kadr ikony.
  glint_s_<id>  to samo pomniejszone dokładnie 2:1 (32×32, piksel ×1); klatka 0 = mała ikona `_s` (też zapisywana stąd).
  insert_<id>   8 klatek · 12 fps · bez pętli, hit_frame 3 (uderzenie w oprawę): kamień opada z góry → rozbłysk
                z promieniami → stygnie i osiada → spoczynek. Klatka 192×192: kadr ikony + 32 px zapasu z każdej strony,
                więc na ekranie pudełko = 1,5 × pudełko kamienia, wspólny środek.
Tylko tokeny palety (Ametyst dodatkowo 5 fioletów), alfa 0/255. Kreska tuszu (void) zostaje na wierzchu refleksu.
Zapisuje taśmy, małe ikony i assets/anim/crystal/crystal.tres. Wersja z grubą siatką (odrzucona przez autora):
art/anim_v3/src/crystal_gruba_siatka/, art/v3/src/icons_piksel/gruba_siatka/.
Użycie: python3 art/anim_v3/crystal_blysk.py ; potem godot --headless --import
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/anim/crystal"
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"] if len(t["value"]) == 7}
sys.path.insert(0, str(ROOT / "art/v3"))
from gen_crystal_amethyst import VIOLET as VIOLET_RGB  # noqa: E402

TOK.update(VIOLET_RGB)
SRC = {
    "garnet": "assets/sprites/v3/cellar/icon_crystal_garnet.png",
    "onyx": "assets/sprites/v3/resources/crystalOnyx.png",
    "opal": "assets/sprites/v3/resources/crystalOpal.png",
    "quartz": "assets/sprites/v3/resources/crystalQuartz.png",
    "amethyst": "assets/sprites/v3/resources/crystalAmethyst.png",
}
REST = {"garnet": 23, "onyx": 25, "opal": 22, "quartz": 24, "amethyst": 27}  # spoczynek w tikach (1/6 s); cykl 4,2–5 s
N, ZOOM, PAD = 64, 2, 16
B = N + 2 * PAD
COOL = ["void-deep", "iron-shadow", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone"]
RED = ["scab-deep", "scab-dark", "scab", "blood", "alarm", "bone-shade", "bone"]
VIOLET = [*VIOLET_RGB, "bone"]
RAMP = {"garnet": RED, "amethyst": VIOLET}
GLOW = {"garnet": "alarm", "amethyst": "violet-5"}
# refleks: środek pasa (x + y na siatce) w dwóch klatkach; iskra (x, y) na krawędzi po stronie wyjścia refleksu
SWEEP = {"garnet": (44, 72), "onyx": (44, 82), "opal": (44, 80), "quartz": (52, 84), "amethyst": (48, 76)}
SPARK = {"garnet": (56, 21), "onyx": (52, 46), "opal": (52, 45), "quartz": (49, 24), "amethyst": (51, 11)}


def rgba(tok):
    return TOK[tok] + (255,)


def load(cid):
    a = np.asarray(Image.open(ROOT / SRC[cid]).convert("RGBA"))[::ZOOM, ::ZOOM].copy()
    assert a.shape == (N, N, 4), cid
    return a


def shift(a, mask, steps, cid):
    """Barwy pod maską o `steps` stopni jaśniej na rampie kamienia; tusz (void) i barwy spoza rampy bez zmian."""
    src, out = a.copy(), a
    ramps = [RAMP.get(cid, COOL)]
    ramps.append(RED if ramps[0] is COOL else COOL)
    done = np.zeros(mask.shape, bool)
    for ramp in ramps:
        for i, t in enumerate(ramp):
            hit = mask & ~done & (src == rgba(t)).all(2)
            out[hit] = rgba(ramp[max(0, min(len(ramp) - 1, i + steps))])
            done |= hit
    return out


def star(a, cx, cy, r, void=True):
    """Czteroramienna iskra bone; ramię szerokie przy środku, piksel obrysu void, żeby trzymała się na jasnym."""
    h, w = a.shape[:2]
    y, x = np.mgrid[:h, :w]
    dx, dy = np.abs(x - cx), np.abs(y - cy)

    def shape(k):
        s = (dx + dy <= max(1, k // 3))
        s |= ((dx == 0) & (dy <= k)) | ((dy == 0) & (dx <= k))
        return s | ((dx <= 1) & (dy <= k // 2)) | ((dy <= 1) & (dx <= k // 2))
    core = shape(r)
    if void:
        p = np.pad(core, 1)
        a[(p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~core] = rgba("void")
    a[core] = rgba("bone")
    tips = core & (np.maximum(dx, dy) > r * .7)
    a[tips] = rgba("bone-shade")


def glint(cid, spark=True):
    base = load(cid)
    y, x = np.mgrid[:N, :N]
    d = x + y
    void = (base == rgba("void")).all(2)
    body = (base[..., 3] > 0) & ~void
    frames = [base]
    for c in SWEEP[cid]:
        f = base.copy()
        shift(f, body & (np.abs(d - c) <= 9), 2, cid)                # poświata pasa: fasety jaśnieją
        shift(f, body & (d >= c - 13) & (d <= c - 10), -2, cid)      # cień za refleksem – widać go na bieli
        shift(f, body & (d >= c + 10) & (d <= c + 12), -2, cid)
        f[body & (np.abs(d - c) <= 5)] = rgba("bone")
        shift(f, body & (d >= c + 14) & (d <= c + 16), 3, cid)       # cienka druga smuga
        frames.append(f)
    f = base.copy()
    sx, sy = SPARK[cid]
    near = (x - sx) ** 2 + (y - sy) ** 2 <= 13 ** 2
    shift(f, body & near, 1, cid)
    if spark:
        star(f, sx, sy, 9)
    frames.append(f)
    return frames


def half(a):
    """Pomniejszenie 2:1: średnia z 2×2 → najbliższa barwa tego samego rysunku, twarda alfa."""
    pal = np.unique(a[a[..., 3] > 0][:, :3], axis=0).astype(float)
    n = a.shape[0] // 2
    q = a.reshape(n, 2, n, 2, 4).astype(float).transpose(0, 2, 1, 3, 4).reshape(n, n, 4, 4)
    on = q[..., 3] > 0
    rgb = (q[..., :3] * on[..., None]).sum(2) / np.maximum(on.sum(2), 1)[..., None]
    out = np.zeros((n, n, 4), np.uint8)
    out[..., :3] = pal[((rgb[:, :, None] - pal) ** 2).sum(3).argmin(2)]
    out[..., 3] = 255
    out[on.sum(2) < 2] = 0
    return out


def glint_s(cid):
    frames = [half(f) for f in glint(cid, False)]
    star(frames[3], SPARK[cid][0] // 2, SPARK[cid][1] // 2, 4)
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
    end = np.where(long, r1, r0 + (r1 - r0) * .7)
    w = wide * np.clip((end - r) / np.maximum(end - r0, 1), 0, 1) ** .6
    f[~stone_on & (r >= r0) & (r <= end) & (r * np.sin(np.radians(off)) <= w)] = rgba(tok)


def insert(cid):
    base = load(cid)
    void = (base == rgba("void")).all(2)
    body = (base[..., 3] > 0) & ~void
    glow = GLOW.get(cid, "bone-shade")
    lit = [shift(base.copy(), body, k, cid) for k in range(4)]
    flash = base.copy()
    flash[body] = rgba("bone")
    frames = [place(base, -12), place(lit[1], -7)]
    f = place(lit[2], -2)                                            # tuż nad oprawą
    frames.append(f)
    f = place(flash, 2)                                              # uderzenie: biały kamień wciśnięty 2 px
    rays(f, f[..., 3] > 0, 24, 47, 3.2, "bone")
    frames.append(f)
    f = place(lit[3], 2)
    rays(f, f[..., 3] > 0, 37, 48, 2.0, glow)
    frames.append(f)
    f = place(lit[1], -1)                                            # odbicie
    for sx, sy, r in ((10, 22, 3), (84, 18, 4), (14, 76, 4), (82, 72, 3)):
        star(f, sx, sy, r, False)
    frames.append(f)
    f = place(base, 0)
    star(f, SPARK[cid][0] + PAD, SPARK[cid][1] + PAD, 7)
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
    for kind, make, n, zoom, dur, fps, loop, hit in (("glint", glint, N, ZOOM, None, 6, True, None),
                                                     ("glint_s", glint_s, N // 2, 1, None, 6, True, None),
                                                     ("insert", insert, B, ZOOM, [1] * 8, 12, False, 3)):
        for cid in SRC:
            fr, file = make(cid), f"crystal_{kind}_{cid}.png"
            strip(fr, OUT / file, zoom)
            if kind == "glint_s":
                p = ROOT / SRC[cid]
                strip(fr[:1], p.with_name(p.stem + "_s.png"), 1)
            anims.append({"file": file, "name": f"{kind}_{cid}", "n": len(fr), "px": n * zoom,
                          "dur": dur or [REST[cid], 1, 1, 1], "fps": fps, "loop": loop, "hit": hit})
    tres(anims)


if __name__ == "__main__":
    main()
