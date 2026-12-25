#!/usr/bin/env python3
"""Rendery (id, światło, żar) -> sprite 120x120 komórek x2 px. python3 pack.py <surowe> <katalog wyjściowy> [podgląd.png]"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
HERE = Path(__file__).resolve().parent
REPO = HERE.parents[4]
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.load(open(REPO / "assets/palette/tokens.json"))["color"]["tokens"] if t["value"][0] == "#"}
N, S, PX = 120, 8, 2
STONE, IRON, RUNE, BRASS, EMBER, DARK, FLAME, SOUL, EYE, RUNEBIG, TRIM, BACK = range(1, 13)
T = lambda *n: np.array([TOK[k] if isinstance(k, str) else TOK[k[0]] * (1 - k[2]) + TOK[k[1]] * k[2] for k in n])
RAMP = {
    STONE: T("iron-shadow", "void", "void-2", "wall-seam", "panel", ("panel", "ash-light", .55), "ash-light", ("ash-light", "flesh", .25)),
    TRIM: T("void", "void-2", "wall-seam", "panel", ("panel", "ash-light", .5), "ash-light", ("ash-light", "flesh", .3), ("ash-light", "flesh", .6)),
    IRON: T("void-deep", "iron-shadow", "void", "void-2", "panel", "ash-light", ("ash-light", "flesh", .3), ("ash-light", "bone-shade", .5)),
    BACK: T("void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel"),
    DARK: T("void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"),
    BRASS: T("iron-shadow", ("void", "gold-dark", .3), ("void", "gold-dark", .6), "gold-dark", ("gold-dark", "gold", .35), ("gold-dark", "gold", .8)),
    SOUL: T(("void", "grace-dark", .7), "grace-dark", ("grace-dark", "grace", .5), "grace", "grace", ("grace", "bone", .3), ("grace", "bone", .6)),
}
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def load(d, n):
    a = np.asarray(Image.open(Path(d) / f"{n}.png").convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)


def sprite(raw, name):
    work = name == "work"
    pid = np.rint(load(raw, name + "_id")[..., 0] / 16).astype(int)
    lit, red, grn = (load(raw, f"{name}_{k}")[..., 0] / 255 for k in ("lit", "red", "green"))
    cnt = np.stack([(pid == i).sum(-1) for i in range(13)], -1).astype(float)
    cnt[..., RUNE] *= 1.35; cnt[..., RUNEBIG] *= 1.35; cnt[..., EYE] *= 1.6; cnt[..., 0] *= 1.15
    P = cnt.argmax(-1)
    m = pid == P[..., None]
    w = np.maximum(m.sum(-1), 1)
    L, Rd, G = ((v * m).sum(-1) / w for v in (lit, red, grn))
    rng = np.random.default_rng(3)
    grain = rng.normal(0, 1, (N, N)); patch = np.kron(rng.normal(0, 1, (N // 3, N // 4)), np.ones((3, 4)))
    out = np.zeros((N, N, 4))
    yy, xx = np.mgrid[:N, :N]
    for i, ramp in RAMP.items():
        k = P == i
        if not k.any():
            continue
        v = np.clip(L / .96, 0, 1) ** .95
        if i in (STONE, TRIM, IRON, BACK):
            v = v + .035 * patch + .02 * grain
        q = np.clip(np.floor(v * len(ramp) + (BAYER[yy % 2, xx % 2] * .35 if i != SOUL else 0)), 0, len(ramp) - 1).astype(int)
        out[k, :3] = ramp[q[k]]
    # żar odbity na żelazie i kamieniu: skokowo, bez mgły
    solid = np.isin(P, (STONE, TRIM, IRON, BACK, DARK, BRASS))
    for f, col in ((np.clip(Rd * 1.25, 0, .72), TOK["blood"]), (np.clip(G * .8, 0, .5), TOK["grace-dark"])):
        f = np.floor(f * 6 + BAYER[yy % 2, xx % 2] * .5) / 6
        f = np.clip(f, 0, 1) * solid
        out[..., :3] = out[..., :3] * (1 - f[..., None]) + (col * (.45 + .75 * np.clip(L, 0, 1))[..., None]) * f[..., None]
    # szkło z żarem: jądro jasne u dołu, płomień w środku
    k = P == EMBER
    ys, xs = np.where(k)
    cx, y0, y1 = xs.mean(), ys.min(), ys.max()
    h = (yy - y0) / max(1, y1 - y0)
    core = 1.25 - np.abs(xx - cx - np.sin(yy * .9) * .8) / 3.4 - (1 - h) * (.35 if work else .75) + .1 * grain
    er = T("scab-dark", "scab", "blood", "alarm", ("alarm", "gold", .45), ("gold", "bone", .5))
    out[k, :3] = er[np.clip(np.floor(core * 5), 0, 5).astype(int)][k]
    k = P == FLAME                      # płomyk znicza
    for s in (slice(0, N // 2), slice(N // 2, N)):
        kk = np.zeros_like(k); kk[:, s] = k[:, s]
        ys, xs = np.where(kk); c = xs.mean(); b = ys.max()
        d = 1 - np.hypot((xx - c) / 3.4, (yy - b + 2.5) / 7)
        out[kk, :3] = T("scab", "blood", "alarm", ("alarm", "gold", .5), ("gold", "bone", .5))[np.clip(np.floor(d * 5.2), 0, 4).astype(int)][kk]
    on = (T("grace", ("grace", "bone", .2))) if work else (T(("scab", "blood", .3), "blood"))
    for r in (RUNE, RUNEBIG):
        k = P == r
        out[k, :3] = on[(L > .5).astype(int)][k]
    out[P == EYE, :3] = TOK["void-deep"]
    # krawędzie wewnętrzne: ciemna rysa tam, gdzie kończy się bryła bliższa innego rodzaju
    glow = np.isin(P, (EMBER, FLAME, RUNE, RUNEBIG, EYE, SOUL))
    for dy, dx in ((-1, 0), (0, -1)):
        Q = np.roll(P, (-dy, -dx), (0, 1))
        e = (P != Q) & (P > 0) & (Q > 0) & ~glow & ~np.isin(Q, (RUNE, RUNEBIG, EYE))
        out[e, :3] *= .72
    body = P > 0
    body[[0, -1]] = False; body[:, [0, -1]] = False
    out[body, 3] = 255
    # kontur na zewnątrz (void-deep), duszek ma kontur ciemnozielony
    ring = np.zeros_like(body); near = np.zeros_like(body)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= np.roll(body, (dy, dx), (0, 1)); near |= np.roll(P == SOUL, (dy, dx), (0, 1))
    out[ring & ~body] = (*TOK["void-deep"], 255)
    g = near & (P != SOUL) & (P != EYE)
    out[g] = (*(TOK["void"] * .55 + TOK["grace-dark"] * .45), 255)
    img = Image.fromarray(np.rint(out).clip(0, 255).astype(np.uint8), "RGBA")
    if work:                            # luźne kłęby ektoplazmy
        for x, y, s in ((49, 40, 2), (74, 27, 2), (71, 15, 1), (46, 22, 1), (77, 43, 1), (52, 12, 1)):
            img.paste(tuple(TOK["grace"].astype(int)) + (255,), (x, y, x + s, y + s))
    return img.resize((N * PX, N * PX), 0)


def preview(ims, dst):
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB")
    o = Image.new("RGB", (1460, 2 * 250 + 2 * 730), (27, 26, 29))
    for i, im in enumerate(ims):
        bg = floor.crop((560 + 250 * i, 640, 800 + 250 * i, 880))
        o.paste(bg, (500 + i * 250, 5))
        o.paste(im, (i * 250, 5), im); o.paste(im, (500 + i * 250, 5), im)
        big = im.resize((720, 720), 0)
        o.paste(big, (i * 730, 250), big)
        bg = bg.resize((720, 720), 0); bg.paste(big, (0, 0), big); o.paste(bg, (i * 730, 980))
    o.crop((0, 0, 1460, 1700)).save(dst)


if __name__ == "__main__":
    ims = [sprite(sys.argv[1], n) for n in ("idle", "work")]
    for im, s in zip(ims, ("", "_work")):
        im.save(Path(sys.argv[2]) / f"trap_soul_separator{s}.png")
        print(im.size, im.getbbox())
    if len(sys.argv) > 3:
        preview(ims, sys.argv[3])
