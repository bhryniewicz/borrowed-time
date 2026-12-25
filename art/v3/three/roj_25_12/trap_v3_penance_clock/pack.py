#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <kadr gry> – rendery → sprite spoczynku i taśmy idle (6), work (8); klatka 240x240."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
C["volt"], C["volt-dark"] = np.array([0x55, 0x9f, 0xe8], float), np.array([0x27, 0x52, 0x90], float)   # błękit prądu (decyzja 25.12)
N, S = 120, 6
mid = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = [C["void"], C["void-2"], C["wall-seam"], C["panel"], mid("panel", "ash-light"), C["ash-light"], mid("ash-light", "flesh-dark", .6)]
STONE = [C["void-2"], C["wall-seam"], C["panel"], mid("panel", "ash-light", .35), mid("panel", "ash-light", .75), C["ash-light"], mid("ash-light", "flesh-dark")]
steel = lambda t: (C["ash-light"] * (1 - t) + C["bone"] * t) * .88 + C["volt"] * .12        # jasna stal; złoto tylko dla monet
STEEL = [C["wall-seam"], C["ash-light"], steel(.12), steel(.24), steel(.42), steel(.85)]          # tarcze przekładni, wahadło, piasta
TIN = [C["void-2"], C["panel"], C["ash-light"], steel(.14), steel(.28), steel(.5)]              # drugi plan przekładni, kulki izolatorów
BACK = [C["void-2"], C["panel"], C["ash-light"], steel(.07), steel(.17), steel(.45)]     # przekładnie w głębi wnęki – ciemniej niż wahadło
COIL = [C["void-2"], mid("void", "volt-dark"), C["volt-dark"], mid("volt-dark", "volt", .35), C["volt"], mid("volt", "bone", .45)]
BONE = [C["flesh-dark"], C["flesh"], mid("flesh", "bone-shade"), C["bone-shade"], C["bone"]]
RAMP = {1: STONE, 2: IRON, 3: IRON[:4], 4: STEEL, 5: BONE, 6: [C["void"], C["void"], C["void-2"]], 7: [C["scab-dark"], C["scab"], C["scab"], C["blood"]], 18: [C["void"], C["volt-dark"], C["volt-dark"], mid("volt-dark", "volt")],
        9: [C["scab-dark"], C["scab-dark"], mid("scab-dark", "scab", .6), C["scab"], C["scab"]], 10: TIN, 16: COIL, 19: BACK,
        12: [C["void-deep"], C["void"], C["void"], C["void-2"]], 13: [C["blood"]], 14: IRON[4:], 15: [C["flesh-dark"], mid("scab", "flesh-dark")]}
DIAL = [C["ash-light"], mid("ash-light", "flesh-dark", .6), C["flesh-dark"], mid("flesh-dark", "flesh", .45), mid("flesh-dark", "flesh", .8)]   # tarcza ciemniejsza niż izolatory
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
            w = c * np.where(np.isin(v // 256, (6, 7, 11, 13, 14, 15, 18)), 1.7, 1.0)      # cienkie znaki nie giną
            p = v[w.argmax()]
            if p:
                m = k == p
                a[y, x] = p // 256, p % 256, i[m, 2].mean(), im["lit"][s].reshape(-1, 4)[m, 0].mean() / 255, im["glow"][s].reshape(-1, 4)[m, 0].mean() / 255, im["volt"][s].reshape(-1, 4)[m, 0].mean() / 255
    return [a[..., i] for i in range(6)]


def paint(raw, pose, ref, phase=0., heat=0., charge=0.):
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
    line &= ~((mat == 9) & cloth_sig) & ~np.isin(mat, (6, 7, 8, 11, 13, 14, 15, 17, 18))
    rim &= ~line & (lit > .3)
    for m, ramp in RAMP.items():
        k = on & (mat == m)
        n = len(ramp)
        base = np.maximum(lit, .4) if m in (4, 10, 16, 19) else lit      # przekładnie czytelne także we wnęce
        t = base * (.82 if m in (1, 2) else .84 if m == 5 else .92) + rim * .24 + BAYER[yy % 2, xx % 2] * (0 if m in (4, 5, 10, 16, 19) else .09)
        if m == 16:
            t = t * (.72 + .34 * min(1., charge))                                 # cewka: w spoczynku przygaszona, przy łukach jasna
        if m in (1, 2, 4, 9, 10, 16, 19):
            t = t + (grain - .5) * (.2 if m in (1, 2) else .06)
        out[k, :3] = np.array(ramp)[np.clip((t[k] * n).astype(int), 0, n - 1)]
        out[k, 3] = 255
    k = on & (mat == 5) & (part == ref["dial"])
    out[k, :3] = np.array(DIAL)[np.clip((np.where(k, lit, 0)[k] * .84 * 5).astype(int), 0, 4)]
    # szkło z żarem: gorąco u dołu, ciemniej w górę, nierówny płomień
    k = np.isin(mat, (8, 17))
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
            if mat[ys[0], xs[0]] == 17:
                hot = [mid("void", "volt-dark"), C["volt-dark"], mid("volt-dark", "volt"), C["volt"], mid("volt", "bone", .55)]
            out[ys, xs, :3] = np.array(hot)[np.clip((f * 5).astype(int), 0, 4)]
            out[ys, xs, 3] = 255
    k = mat == 11
    out[k] = (*C["bone"], 255)
    out[line, :3] = C["void-deep"]
    # odblask żaru na metalu i kamieniu
    for src, hi, lo in ((glow, "blood", "scab"), (volt, "volt", "volt-dark")):
        g = np.floor(np.clip(src * 1.15, 0, 1) * 5) / 5 * np.isin(mat, (1, 2, 3, 4, 10, 12, 14, 16, 19)) * ~line
        hot = np.where((g > .55)[..., None], C[hi], C[lo])
        out[..., :3] = out[..., :3] * (1 - g[..., None] * .62) + hot * g[..., None] * .62
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on & (mat != 11), dx, dy, False)
    halo = np.zeros_like(on)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            halo |= shift(mat == 11, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    out[halo & ~on & ~ring] = (*C["volt"], 255)
    assert not (on[0].any() or on[-1].any() or on[:, 0].any() or on[:, -1].any()), "bryła dotyka brzegu"
    ys, xs = np.where(out[..., 3] > 0)
    print(pose, "bryła w komórkach", xs.min(), xs.max(), ys.min(), ys.max(), "kolory", len(np.unique(out.reshape(-1, 4).round(), axis=0)))
    return Image.fromarray(out.round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST)


def load_ref(raw):
    mat, part, *_ = cells(raw, "idle0")
    hot = np.unique(part[np.isin(mat, (8, 17))])                 # kolejność ze scene.js: palenisko, wahadło, kula cewki, szkło
    ref = {q: np.where(np.isin(mat, (8, 17)) & (part == q)) for q in np.delete(hot, 1)}      # wahadło się rusza – liczy samo
    v, c = np.unique(part[mat == 5], return_counts=True)
    return ref | {"dial": v[c.argmax()]}


def moving(ims):
    a = np.stack([np.asarray(i) for i in ims])
    return (a != a[:1]).any((0, 3))


def check(name, new, old):
    a, b = (np.asarray(i.convert("RGBA")).astype(int) for i in (new, old))
    o = a[..., 3] > 0
    r, g, bl = a[..., 0], a[..., 1], a[..., 2]
    gold = sum(int(((a[..., :3] == C[k]).all(-1) & o).sum()) for k in ("gold", "gold-dark"))
    warm = int((o & (r > bl + 25) & (g > bl + 12)).sum())                       # także odcienie pośrednie złota i brązu
    blue, green = int((o & (bl > r + 40) & (bl > g + 20)).sum()), int((o & (g > r + 15) & (g > bl + 15)).sum())
    print(f"{name}: złoto {gold} (odcienie {warm}), różnica alfy {int((a[..., 3] != b[..., 3]).sum())}, niebieskie {blue}, zielone {green}")


def preview(strips, old, game, dst):
    W, bg = 240, Image.open(game).convert("RGB")
    floor = bg.crop((60, 640, 300, 880))
    sheet = Image.new("RGB", (W * 8, W * 3 + 20), "#1b1a1d")
    def put(im, x, y, w=W):
        t = floor.resize((w, w)); s = im.resize((w, w), Image.LANCZOS) if w != W else im
        t.paste(s, (0, 0), s); sheet.paste(t, (x, y))
    x = 0
    for im in (old["idle"][0], strips["idle"][0], old["work"][HIT], strips["work"][HIT]):
        put(im, x, 0); x += W
    for j, im in enumerate((old["idle"][0], strips["idle"][0], old["work"][HIT], strips["work"][HIT])):
        put(im, x + 10 + j * 130, 0, 120)
    for i, im in enumerate(strips["work"]):
        put(old["work"][i], i * W, W + 10); put(im, i * W, W * 2 + 20)
    sheet.save(dst / "podglad.png")
    z = Image.new("RGB", (1440, 720)); [z.paste(sheet.crop((W * i, 0, W * i + W, W)).resize((720, 720), Image.NEAREST), (720 * j, 0)) for j, i in enumerate((1, 3))]
    z.save(dst / "podglad_x3.png")


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    poses = json.loads((Path(__file__).parent / "poses.json").read_text())
    HIT, ref, strips, old = poses["hit_frame"], load_ref(raw), {}, {}
    for k in ("idle", "work"):
        n = len(poses[k])
        ims = strips[k] = [paint(raw, f"{k}{i}", ref, i / n, q.get("heat", 0), q.get("light", 0)) for i, q in enumerate(poses[k])]
        s = Image.new("RGBA", (240 * n, 240))
        for i, im in enumerate(ims):
            s.paste(im, (240 * i, 0))
        s.save(OUT / f"trap_v3_penance_clock_{k}.png", optimize=True)
        o = Image.open(OUT / f"anim_trap_penance_clock_{k}.png").convert("RGBA")
        old[k] = [o.crop((240 * i, 0, 240 * i + 240, 240)) for i in range(n)]
        check(k, s, o)
    strips["idle"][0].save(OUT / "trap_v3_penance_clock.png", optimize=True)
    check("spoczynek", strips["idle"][0], Image.open(OUT / "trap_penance_clock.png"))
    preview(strips, old, sys.argv[3], dst)
