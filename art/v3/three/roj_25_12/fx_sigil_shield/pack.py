#!/usr/bin/env python3
"""python3 pack.py <surowe> <katalog wyników> – dane z render.mjs → taśmy 160×160 (komórka 2 px), barwy z tokenów."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
N, K = 80, 16
mix = lambda a, b, t: TOK[a] * (1 - t) + TOK[b] * t


def ramp(dark, main):  # 6 tonów: cień … żar
    return np.array([mix("void", dark, .55), mix("void", dark, .95), mix(dark, main, .5), TOK[main], mix(main, "bone", .5), TOK["bone"]])


LOOKS = {"green": ramp("grace-dark", "grace"), "gold": ramp("gold-dark", "gold")}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16


def cells(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float) / 255
    return a.reshape(N, K, N, K, 4).swapaxes(1, 2).reshape(N, N, K * K, 4)


def read(p):
    s = cells(p); on = s[..., 3] > .5; cov = on.mean(-1); w = np.maximum(on.sum(-1), 1)
    ids = np.where(on, np.rint(s[..., 1] * 16), 0)
    part = np.array([[np.bincount(ids[y, x].astype(int), minlength=8)[1:].argmax() + 1 for x in range(N)] for y in range(N)])
    return cov, (s[..., 0] * on).sum(-1) / w, part, (s[..., 2] * on).sum(-1) / w


def grow(m, diag=False):
    r = m.copy()
    r[1:] |= m[:-1]; r[:-1] |= m[1:]; r[:, 1:] |= m[:, :-1]; r[:, :-1] |= m[:, 1:]
    return grow_d(m, r) if diag else r


def grow_d(m, r):
    r[1:, 1:] |= m[:-1, :-1]; r[:-1, :-1] |= m[1:, 1:]; r[1:, :-1] |= m[:-1, 1:]; r[:-1, 1:] |= m[1:, :-1]
    return r


def frame(raw, kind, f, look, pulse, fade=1., flash=0.):
    R = LOOKS[look]; out = np.zeros((N, N, 4))
    cov, lit, part, hot = read(raw / f"{kind}_solid_{f}.png")
    fc, gl, _, fh = read(raw / f"{kind}_film_{f}.png")
    solid, film = cov >= .42, fc >= .5
    th = np.tile(BAYER, (N // 4, N // 4))
    yy, xx = np.mgrid[:N, :N]; rad = np.hypot(xx - 39.5, yy - 39.5) / 33
    # szyba: ledwie widoczna, gęstsza przy obręczy; połysk z lewej-góry; schodki alfy
    a = .07 + .13 * np.clip(rad, 0, 1) ** 3 + .05 * pulse + .22 * gl + .5 * flash + (.3 if kind == 'break' else 0)
    a = np.floor(a * 12 + th * .8) / 12
    out[film, :3] = R[3 if flash else 2]; out[film, 3] = a[film] * fade
    edge = film & (fh > .35)
    out[edge, :3] = R[4]; out[edge, 3] = .85 * fade
    # poświata wokół kresek: 3 schodki
    m = solid
    for al in (.30 + .20 * pulse, .13 + .13 * pulse, .04 + .08 * pulse):
        g = grow(m, al < .3); new = g & ~m & ~edge & ((rad > .9) | (al > .25))
        out[new, :3] = np.where((out[new, 3] > al * fade)[:, None], out[new, :3], R[2])
        out[new, 3] = np.maximum(out[new, 3], al * fade); m = g
    # kontur void od strony cienia (prawo-dół), żeby znak trzymał się na zielonej posadzce
    sh = np.zeros_like(solid); sh[1:, 1:] = solid[:-1, :-1]; sh[1:] |= solid[:-1]; sh &= ~solid
    out[sh, :3] = TOK["void"]; out[sh, 3] = .72 * fade
    # bryła: światło → ton; znak i tarcza żarzą się o stopień mocniej
    base = np.choose(np.clip(part, 0, 5), [0, .9, 1.3, .5, 1.5, 2.1])
    sweep = np.clip((79 - xx - yy) / 60, -1, 1)  # światło z lewej-góry po całej obręczy
    t = base + .35 + lit * 2.0 + sweep * .9 + pulse * .8 * np.choose(np.clip(part, 0, 5), [0, .5, 1, .5, 1, 1.3]) + 2.5 * flash + (hot > .4) * 2
    lv = np.clip(np.floor(t + (th - .5) * .35), 0, 5).astype(int)
    out[solid, :3] = R[lv[solid]]; out[solid, 3] = fade
    return out


def sheet(fr):
    a = np.concatenate(fr, 1); a[..., 3] *= 255
    a = np.rint(np.clip(a, 0, 255)).astype(np.uint8); a[a[..., 3] == 0] = 0
    return Image.fromarray(a).resize((a.shape[1] * 2, a.shape[0] * 2), Image.NEAREST)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    for look, name in (("green", ""), ("gold", "_immune")):
        sheet([frame(raw, "loop", i, look, .5 - .5 * np.cos(i * np.pi / 4)) for i in range(8)]).save(dst / f"fx_sigil_shield{name}.png")
    sheet([frame(raw, "break", i, "green", [1, .8, .5, .3, .1, 0][i], [1, 1, .95, .75, .5, .25][i], [.8, .3, 0, 0, 0, 0][i])
           for i in range(6)]).save(dst / "fx_sigil_shield_break.png")
