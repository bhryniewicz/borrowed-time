#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <kadr gry> – rendery → taśmy idle (6) i work (8), klatka 240x240."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
N, S = 120, 6
mid = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = [C["void"], C["void-2"], C["wall-seam"], C["panel"], mid("panel", "ash-light"), C["ash-light"], mid("ash-light", "flesh-dark", .6)]
STONE = [C["void-2"], C["wall-seam"], C["panel"], mid("panel", "ash-light", .35), mid("panel", "ash-light", .75), C["ash-light"], mid("ash-light", "flesh-dark")]
BRASS = [C["void-2"], mid("void", "gold-dark", .35), mid("void", "gold-dark", .65), C["gold-dark"], mid("gold-dark", "gold", .4), C["gold"]]
COPPER = [C["void-2"], C["scab-dark"], mid("scab-dark", "gold-dark", .35), mid("scab-dark", "gold-dark", .7), mid("gold-dark", "flesh-dark"), mid("flesh-dark", "gold", .5)]
BONE = [C["flesh-dark"], C["flesh"], mid("flesh", "bone-shade"), C["bone-shade"], C["bone"]]
RAMP = {1: STONE, 2: IRON, 3: IRON[:4], 4: BRASS, 5: BONE, 6: [C["void"], C["void"], C["void-2"]], 7: [C["scab"], C["blood"], C["alarm"], C["alarm"]],
        9: [C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], mid("scab", "blood")], 10: COPPER,
        12: [C["void-deep"], C["void"], C["void"], C["void-2"]], 13: [C["blood"], C["blood"], C["alarm"]], 14: IRON[4:], 15: [C["flesh-dark"], mid("scab", "flesh-dark")]}
DIAL = [C["ash-light"], mid("ash-light", "flesh-dark", .6), C["flesh-dark"], mid("flesh-dark", "flesh", .45), mid("flesh-dark", "flesh", .8)]   # tarcza ciemniejsza niż izolatory
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(raw, pose):
    im = {k: np.asarray(Image.open(raw / f"{pose}_{k}.png").convert("RGBA")).astype(int) for k in ("id", "lit", "glow")}
    a = np.zeros((N, N, 5))
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            i = im["id"][s].reshape(-1, 4)
            k = np.where(i[:, 3] > 0, i[:, 0] * 256 + i[:, 1], 0)
            v, c = np.unique(k, return_counts=True)
            w = c * np.where(np.isin(v // 256, (6, 7, 11, 13, 14, 15)), 1.7, 1.0)      # cienkie znaki nie giną
            p = v[w.argmax()]
            if p:
                m = k == p
                a[y, x] = p // 256, p % 256, i[m, 2].mean(), im["lit"][s].reshape(-1, 4)[m, 0].mean() / 255, im["glow"][s].reshape(-1, 4)[m, 0].mean() / 255
    return [a[..., i] for i in range(5)]


def paint(raw, pose, ref, phase=0., heat=0.):
    """ref – {część: (ys, xs)} żaru z idle0 (stały gradient mimo zasłaniania), phase – faza pętli 0..1, heat – ładunek."""
    mat, part, z, lit, glow = cells(raw, pose)
    mat = mat.astype(int)
    on = mat > 0
    rng = np.random.default_rng(7)
    grain = np.kron(rng.random((N // 2, N // 2)), np.ones((2, 2))) * .6 + rng.random((N, N)) * .4   # plamy rdzy i sadzy
    yy, xx = np.mgrid[0:N, 0:N]
    out = np.zeros((N, N, 4))
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    cloth_sig = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        cloth_sig |= shift(mat, dx, dy) == 13
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (z - zq > 1.6)                        # sąsiad wyraźnie bliżej
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & ((mq == 0) | ((q != part) & (z - zq < -1.2)))              # brzeg od światła
    line &= ~((mat == 9) & cloth_sig) & ~np.isin(mat, (6, 7, 8, 11, 13, 14, 15))
    rim &= ~line & (lit > .3)
    for m, ramp in RAMP.items():
        k = on & (mat == m)
        n = len(ramp)
        base = np.maximum(lit, .4) if m in (4, 10) else lit      # przekładnie czytelne także we wnęce
        t = base * (.82 if m in (1, 2) else .84 if m == 5 else .92) + rim * .24 + BAYER[yy % 2, xx % 2] * (0 if m in (4, 5, 10) else .09)
        if m in (1, 2, 4, 9, 10):
            t = t + (grain - .5) * (.2 if m in (1, 2) else .06)
        out[k, :3] = np.array(ramp)[np.clip((t[k] * n).astype(int), 0, n - 1)]
        out[k, 3] = 255
    k = on & (mat == 5) & (part == ref["dial"])
    out[k, :3] = np.array(DIAL)[np.clip((np.where(k, lit, 0)[k] * .84 * 5).astype(int), 0, 4)]
    # szkło z żarem: gorąco u dołu, ciemniej w górę, nierówny płomień
    k = mat == 8
    if k.any():
        for p in np.unique(part[k]):
            q = k & (part == p)
            ys, xs = np.where(q)
            ry, rx = ref[p] if p in ref else (ys, xs)
            h = (ys - ry.min()) / max(1, np.ptp(ry))
            ph = ys * .7 + grain[ys, xs] * 6
            flick = .17 * (np.sin(2 * np.pi * phase + ph) - np.sin(ph)) + heat
            f = h * .75 + (grain[ys, xs] - .5) * .55 + .28 * (1 - np.abs(xs - rx.mean()) / max(1, np.ptp(rx) / 2)) + (.12 if np.ptp(ry) < 14 else -.05) + flick
            hot = [C["scab-dark"], C["scab"], C["blood"], C["alarm"], mid("alarm", "bone", .35)]
            out[ys, xs, :3] = np.array(hot)[np.clip((f * 5).astype(int), 0, 4)]
            out[ys, xs, 3] = 255
    k = mat == 11
    out[k] = (*C["bone"], 255)
    out[line, :3] = C["void-deep"]
    # odblask żaru na metalu i kamieniu
    g = np.floor(np.clip(glow * 1.15, 0, 1) * 5) / 5 * np.isin(mat, (1, 2, 3, 4, 10, 12, 14)) * ~line
    hot = np.where((g > .55)[..., None], C["blood"], C["scab"])
    out[..., :3] = out[..., :3] * (1 - g[..., None] * .62) + hot * g[..., None] * .62
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on & (mat != 11), dx, dy, False)
    halo = np.zeros_like(on)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            halo |= shift(mat == 11, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    out[halo & ~on & ~ring] = (*C["blood"], 255)
    assert not (on[0].any() or on[-1].any() or on[:, 0].any() or on[:, -1].any()), "bryła dotyka brzegu"
    ys, xs = np.where(out[..., 3] > 0)
    print(pose, "bryła w komórkach", xs.min(), xs.max(), ys.min(), ys.max(), "kolory", len(np.unique(out.reshape(-1, 4).round(), axis=0)))
    return Image.fromarray(out.round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST)


def load_ref(raw):
    mat, part, *_ = cells(raw, "idle0")
    hot = np.unique(part[mat == 8])                 # kolejność ze scene.js: palenisko, wahadło, kula cewki, szkło
    ref = {q: np.where((mat == 8) & (part == q)) for q in np.delete(hot, 1)}      # wahadło się rusza – liczy samo
    v, c = np.unique(part[mat == 5], return_counts=True)
    return ref | {"dial": v[c.argmax()]}


def moving(ims):
    a = np.stack([np.asarray(i) for i in ims])
    return (a != a[:1]).any((0, 3))


def preview(strips, base, game, dst):
    W, bg = 240, Image.open(game).convert("RGB")
    floor = bg.crop((440, 600, 440 + W, 600 + W))
    sheet = Image.new("RGB", (W * 8, W * 4 + 260), "#1b1a1d")
    for r, ims in enumerate(strips.values()):
        for i, im in enumerate(ims):
            t = floor.copy() if i % 2 else Image.new("RGB", (W, W), "#1b1a1d")
            t.paste(im, (0, 0), im)
            sheet.paste(t, (i * W, r * 2 * W))
            a = np.asarray(ims[i - 1]).astype(int)              # maska: zmiana względem poprzedniej klatki
            m = (np.asarray(im).astype(int) != a).any(-1)
            g = np.repeat(np.asarray(im)[..., :3].mean(-1, keepdims=True) * .5, 3, -1)
            g[m] = (232, 40, 40)
            sheet.paste(Image.fromarray(g.astype(np.uint8)), (i * W, (r * 2 + 1) * W))
    y, x = W * 4 + 10, 0
    for im in (base, strips["idle"][0], strips["work"][HIT]):
        for f in (Image.NEAREST, Image.LANCZOS):
            t = floor.resize((120, 120)); s = im.resize((120, 120), f); t.paste(s, (0, 0), s)
            sheet.paste(t, (x, y)); x += 130
    for im in (base, strips["idle"][0], strips["work"][HIT]):
        t = floor.copy(); t.paste(im, (0, 0), im); sheet.paste(t, (x, y)); x += 250
    sheet.save(dst / "podglad.png")
    fr = []
    for k in range(48):
        t = Image.new("RGB", (W * 2, W), "#1b1a1d")
        for j, ims in enumerate(strips.values()):
            t.paste(floor, (j * W, 0)); im = ims[k % len(ims)]; t.paste(im, (j * W, 0), im)
        fr.append(t.resize((W * 4, W * 2), Image.NEAREST).quantize(128, dither=Image.Dither.NONE))
    fr[0].save(dst / "podglad.gif", save_all=True, append_images=fr[1:24], duration=100, loop=0)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    poses = json.loads((Path(__file__).parent / "poses.json").read_text())
    HIT, ref, strips = poses["hit_frame"], load_ref(raw), {}
    for k in ("idle", "work"):
        n = len(poses[k])
        ims = strips[k] = [paint(raw, f"{k}{i}", ref, i / n, q.get("heat", 0)) for i, q in enumerate(poses[k])]
        s = Image.new("RGBA", (240 * n, 240))
        for i, im in enumerate(ims):
            s.paste(im, (240 * i, 0))
        s.save(OUT / f"anim_trap_penance_clock_{k}.png", optimize=True)
        print(k, "zmienne px", int(moving(ims).sum()), "z", int((np.asarray(ims[0])[..., 3] > 0).sum()))
    base = Image.open(OUT / "trap_penance_clock.png").convert("RGBA")
    df = (np.asarray(base) != np.asarray(strips["idle"][0])).any(-1)
    ys, xs = np.where(df)
    print("idle0 vs sprite spoczynku: px", len(ys), "bbox", (xs.min(), ys.min(), xs.max(), ys.max()) if len(ys) else "-")
    preview(strips, base, sys.argv[3], dst)
