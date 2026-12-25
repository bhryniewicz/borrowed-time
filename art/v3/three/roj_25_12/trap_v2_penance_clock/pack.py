#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <kadr gry> – rendery → taśmy idle (6) i work (8), klatka 240x240."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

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
        9: [C["scab-dark"], C["scab"], mid("scab", "blood"), C["blood"], C["blood"]], 10: COPPER,
        12: [C["void-deep"], C["void"], C["void"], C["void-2"]], 13: [C["bone-shade"], C["bone"]], 16: [C["scab"], C["blood"], C["blood"], mid("blood", "alarm"), C["alarm"]], 17: [C["alarm"], mid("alarm", "bone", .35)], 14: IRON[4:], 15: [C["flesh-dark"], mid("scab", "flesh-dark")]}
DIAL = [C["flesh-dark"], C["flesh"], mid("flesh", "bone-shade"), C["bone-shade"], C["bone-shade"]]
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(raw, pose):
    im = {k: np.asarray(Image.open(raw / f"{pose}_{k}.png").convert("RGBA")).astype(int) for k in ("id", "lit", "glow", "volt")}
    a = np.zeros((N, N, 6))
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            i = im["id"][s].reshape(-1, 4)
            k = np.where(i[:, 3] > 0, i[:, 0] * 256 + i[:, 1], 0)
            v, c = np.unique(k, return_counts=True)
            w = c * np.where(np.isin(v // 256, (6, 11, 13)), 1.5, 1.0)      # cienkie znaki nie giną
            p = v[w.argmax()]
            if p:
                m = k == p
                a[y, x] = p // 256, p % 256, i[m, 2].mean(), im["lit"][s].reshape(-1, 4)[m, 0].mean() / 255, im["glow"][s].reshape(-1, 4)[m, 0].mean() / 255, im["volt"][s].reshape(-1, 4)[m, 0].mean() / 255
    return [a[..., i] for i in range(6)]


def paint(raw, pose, ref, phase=0., heat=0.):
    """ref – {część: (ys, xs)} żaru z idle0 (stały gradient mimo zasłaniania), phase – faza pętli 0..1, heat – ładunek."""
    mat, part, z, lit, glow, volt = cells(raw, pose)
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
    line &= ~((mat == 9) & cloth_sig) & ~np.isin(mat, (6, 8, 11, 13, 16, 17))
    rim &= ~line & (lit > .3)
    for m, ramp in RAMP.items():
        k = on & (mat == m)
        n = len(ramp)
        base = np.maximum(lit, .4) if m in (4, 10) else lit      # przekładnie czytelne także we wnęce
        t = base * (.82 if m in (1, 2) else .84 if m == 5 else .92) + rim * .24 + BAYER[yy % 2, xx % 2] * (0 if m in (4, 5, 9, 10, 16, 17) else .09)
        if m in (1, 2, 4, 9, 10):
            t = t + (grain - .5) * (.12 if m in (1, 2) else .04)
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
    g = np.floor(np.clip(volt, 0, 1) * 4) / 4 * np.isin(mat, (1, 2, 3, 5, 10)) * ~line        # błysk wyładowania
    out[..., :3] = out[..., :3] * (1 - g[..., None] * .6) + C["volt"] * g[..., None] * .6
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on & (mat != 11), dx, dy, False)
    halo, halo2 = np.zeros_like(on), np.zeros_like(on)
    for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2), (1, 1), (-1, 1), (1, -1), (-1, -1)):
        halo2 |= shift(mat == 11, dx, dy, False)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        halo |= shift(mat == 11, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    out[halo2 & ~on & ~ring] = (*C["volt-dark"], 255)
    out[halo & (mat != 11)] = (*C["volt"], 255)
    assert not (on[0].any() or on[-1].any() or on[:, 0].any() or on[:, -1].any()), "bryła dotyka brzegu"
    ys, xs = np.where(out[..., 3] > 0)
    print(pose, "bryła w komórkach", xs.min(), xs.max(), ys.min(), ys.max(), "kolory", len(np.unique(out.reshape(-1, 4).round(), axis=0)))
    MOV[pose] = np.isin(part, META["moving"]) & on | (mat == 11) | (mat == 8) | (volt > .01) & on | halo | halo2
    return Image.fromarray(out.round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST)


def load_ref(raw):
    mat, part, *_ = cells(raw, "idle0")
    return {META[n]: np.where((mat == 8) & (part == META[n])) for n in ("hearth", "ball", "glass")} | {"dial": META["dial"]}


def check(name, ims):
    """Zmiana poza ruchomymi (+1 komórka konturu) = drganie części nieruchomej."""
    a = np.stack([np.asarray(i)[::2, ::2] for i in ims])
    ch = (a != a[:1]).any((0, 3))
    ok = np.any([MOV[f"{name}{i}"] for i in range(len(ims))], 0)
    for _ in range(1):
        ok = ok | shift(ok, 1, 0, False) | shift(ok, -1, 0, False) | shift(ok, 0, 1, False) | shift(ok, 0, -1, False)
    print(name, "zmienne komórki", int(ch.sum()), "z", int((a[0, ..., 3] > 0).sum()), "| poza ruchomymi:", int((ch & ~ok).sum()), np.argwhere(ch & ~ok).tolist())


def preview(strips, game, dst):
    W, floor = 240, Image.open(game).convert("RGB").crop((150, 690, 390, 930))
    font = lambda n: ImageFont.truetype(str(next((ROOT / "assets").rglob("*ilkscreen*.ttf"))), n)
    v1 = {k: Image.open(OUT / f"anim_trap_penance_clock_{f}.png").convert("RGBA") for k, f in (("idle", "idle"), ("work", "work_volt"))}
    v1 = {k: [s.crop((i * W, 0, i * W + W, W)) for i in range(s.width // W)] for k, s in v1.items()}
    def put(im, n=W):
        t = floor.resize((W, W)).crop((0, 0, n, n)); im = im.resize((n, n), Image.NEAREST); t.paste(im, (0, 0), im); return t
    sheet = Image.new("RGB", (W * 8, 24 + W + 24 + W * 2), "#1b1a1d"); d = ImageDraw.Draw(sheet)
    x = 0
    for lab, src in (("V1", v1), ("V2", strips)):
        for k, i in (("idle", 0), ("work", HIT)):
            sheet.paste(put(src[k][i]), (x, 24)); d.text((x + 6, 4), f"{lab} {k} {i}", "#f3d8d8", font(16)); x += W
    d.text((x + 6, 4), "120 PX: GORA V1, DOL V2", "#f3d8d8", font(16))
    for r, src in enumerate((v1, strips)):
        for j, (k, i) in enumerate((("idle", 0), ("idle", 2), ("work", 0), ("work", 2), ("work", 4), ("work", HIT), ("work", 7))):
            sheet.paste(put(src[k][i], 120), (x + j * 134, 24 + r * 120))
    d.text((6, W + 28), "V2: IDLE 6 KL., WORK 8 KL.", "#f3d8d8", font(16))
    for r, ims in enumerate(strips.values()):
        for i, im in enumerate(ims):
            sheet.paste(put(im), (i * W, 48 + W * (r + 1)))
    sheet.save(dst / "podglad.png")
    fr = []
    for t in range(24):                       # 10 kl./s; u góry 240 px, u dołu 120 px; v1 | v2; dwie pętle pracy, potem spoczynek
        k, i = ("work", t) if t < 8 else ("idle", (t - 8) // 2 % 6) if t < 20 else ("work", 0)
        if t >= 20: continue
        c = Image.new("RGB", (W * 2, W + 120), "#1b1a1d")
        for j, src in enumerate((v1, strips)):
            c.paste(put(src[k][i % len(src[k])]), (j * W, 0)); c.paste(put(src[k][i % len(src[k])], 120), (j * W + 60, W))
        fr.append(c.resize((W * 4, W * 2 + 240), Image.NEAREST).quantize(160, dither=Image.Dither.NONE))
    fr[0].save(dst / "podglad.gif", save_all=True, append_images=fr[1:], duration=100, loop=0)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    poses, META, MOV = json.loads((Path(__file__).parent / "poses.json").read_text()), json.loads((raw / "meta.json").read_text()), {}
    HIT, ref, strips = poses["hit_frame"], load_ref(raw), {}
    for k in ("idle", "work"):
        n = len(poses[k])
        ims = strips[k] = [paint(raw, f"{k}{i}", ref, i / n, q.get("heat", 0)) for i, q in enumerate(poses[k])]
        s = Image.new("RGBA", (240 * n, 240))
        for i, im in enumerate(ims):
            s.paste(im, (240 * i, 0))
        s.save(OUT / f"trap_v2_penance_clock_{k}.png", optimize=True)
        check(k, ims)
    print("work0 == idle0:", strips["idle"][0].tobytes() == strips["work"][0].tobytes())
    strips["idle"][0].save(OUT / "trap_v2_penance_clock.png", optimize=True)
    preview(strips, sys.argv[3], dst)
