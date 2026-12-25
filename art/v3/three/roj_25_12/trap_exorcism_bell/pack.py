#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/trap_exorcism_bell{,_work}.png (240×240)

Komórka 2×2 px bierze część zajmującą w niej najwięcej miejsca i jej średnie światło; ton z rampy materiału (tokeny
i tony pomiędzy nimi), do tego zacieki, jasny brzeg od lewej-góry, kontury między częściami i kontur zewnętrzny."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 120, 8


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
STEEL = [C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .6), C["flesh-dark"]]
STONE = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "panel", .5), C["panel"], mix("panel", "ash-light", .5)]
BRASS = [C["void"], mix("void", "gold-dark", .2), mix("void", "gold-dark", .4), mix("void", "gold-dark", .6),
         mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .6)]
BELL = [C["void"], mix("void", "gold-dark", .16), mix("void", "gold-dark", .34), mix("void", "gold-dark", .54),
        mix("void", "gold-dark", .76), C["gold-dark"], mix("gold-dark", "gold", .5)]
CLOTH = [C["void"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "blood", .4), mix("scab", "blood", .6)]
DARK = [C["void-deep"]] * 7
MARK = [mix("scab", "flesh-dark", .4)] * 7
RAMP = {1: IRON, 2: BRASS, 3: STONE, 4: CLOTH, 7: BELL, 8: DARK, 9: MARK, 10: STEEL}


def noise(cell, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((N // cell + 2, N // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((N, N), Image.BICUBIC)) - .5


def shift(a, dx, dy, fill):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def load(raw, kind, name):
    a = np.asarray(Image.open(raw / f"{kind}_{name}.png").convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)


def sprite(raw, kind):
    I, L, E = (load(raw, kind, k) for k in ("id", "lit", "ember"))
    part, mat = np.zeros((N, N), int), np.zeros((N, N), int)
    z, lum, emb = np.ones((N, N)) * 999, np.zeros((N, N)), np.zeros((N, N))
    for y in range(N):
        for x in range(N):
            c = I[y, x]
            on = c[:, 3] > 128
            if on.mean() < .42:
                continue
            v, k = np.unique(c[on, 0], return_counts=True)
            sig = on & (c[:, 1] == 6)
            p = c[sig, 0][0] if sig.mean() > .42 else v[k.argmax()]     # rowek znaku nie ginie w większości
            m = on & (c[:, 0] == p)
            part[y, x], mat[y, x], z[y, x] = p, c[m, 1][0], c[m, 2].mean()
            lum[y, x], emb[y, x] = L[y, x][m, 0].mean() / 255, E[y, x][m, 0].mean() / 255
    on = part > 0
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy, 0), shift(z, dx, dy, 999.)
        line |= on & (q > 0) & (q != part) & (z - zq > 3.2)            # kontur na dalszej części
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & (q != part) & (zq - z > 1.5)
    t = np.clip(lum * 1.02, 0, 1) ** .9 * 5.6
    wear = noise(9, 3) * 1.5 + noise(3, 5) * 1.0 + noise(1, 7) * .5
    drip = np.asarray(Image.fromarray(np.random.default_rng(9).random((12, N)).astype(np.float32)).resize((N, N), Image.BICUBIC)) - .5
    t += np.where(mat == 4, 0, wear + drip * .9)
    t += np.where(rim, 1.1, 0)
    t -= np.where(line, 2.4, 0)
    y = np.mgrid[0:N, 0:N][0]
    t -= np.clip((y - 96) / 24, 0, 1) * 1.1                            # dół ginie w mroku posadzki
    idx = np.clip(np.round(t), 0, 6).astype(int)
    out = np.zeros((N, N, 4))
    for k, ramp in RAMP.items():
        m = mat == k
        out[m, :3] = np.array(ramp)[idx[m]]
    red = np.round(np.clip(emb * .8, 0, .34) * 9) / 9                 # łuna skokowo, nie gładko
    k = on & ~line & (mat != 5)
    out[k, :3] = out[k, :3] * (1 - red[k, None] * .6) + C["blood"] * red[k, None] * .75
    # żar: rdzeń jasny u dołu, brzeg ciemny
    for p in np.unique(part[mat == 5]):
        yy, xx = np.where((part == p))
        cx, y1, w, h = xx.mean(), yy.max(), max(np.ptp(xx) / 2, 1), max(np.ptp(yy), 1)
        d = np.abs(xx - cx) / w * .9 + (y1 - yy) / h * .8 + noise(2, 11)[yy, xx] * .7
        out[yy, xx, :3] = np.array([mix("alarm", "bone", .35), C["alarm"], C["blood"], C["scab"]])[np.clip((d * 2.6).astype(int), 0, 3)]
    sig = mat == 6
    if kind == "work":
        out[sig, :3] = np.where(noise(3, 4)[sig, None] > .16, mix("alarm", "bone", .4), C["alarm"])
        halo = np.zeros((N, N))
        for dx in range(-3, 4):
            for dy in range(-3, 4):
                halo = np.maximum(halo, shift(sig.astype(float), dx, dy, 0.) * np.clip(1 - np.hypot(dx, dy) / 3.4, 0, 1))
        h = (np.round(halo * 4) / 4 * .6)[..., None] * (np.isin(mat, [7]))[..., None]
        out[..., :3] = out[..., :3] * (1 - h) + C["blood"] * h
    else:
        out[sig, :3] = mix("void", "scab-dark", .5)
        lip = shift(sig, 1, 1, False) & (mat == 7)                     # jasna krawędź rowka od prawej-dołu
        out[lip, :3] = BELL[5]
    out[on, 3] = 255
    ring = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    im = Image.fromarray(np.round(out).astype(np.uint8), "RGBA")
    print(kind, "bbox", im.getbbox(), "kolorów", len(np.unique(out[on][:, :3].round(), axis=0)))
    return im.resize((N * 2, N * 2), Image.NEAREST)


def preview(ims, dst):
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB")
    sheet = Image.new("RGB", (1460, 1720), "#1b1a1d")
    for i, im in enumerate(ims):
        sheet.paste(im, (10 + i * 250, 10), im)
        big = im.resize((720, 720), Image.NEAREST)
        sheet.paste(big, (5 + i * 730, 270), big)
        f = floor.crop((560, 600, 800, 840))
        f.paste(im, (0, 0), im)
        sheet.paste(f.resize((720, 720), Image.NEAREST), (5 + i * 730, 995))
    f = floor.crop((520, 580, 1400, 840))
    for i, im in enumerate(ims):
        f.paste(im, (120 + i * 330, 5), im)
    sheet.paste(f, (540, 5))
    sheet.save(dst / "podglad.png")


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    ims = [sprite(raw, k) for k in ("idle", "work")]
    for im, s in zip(ims, ("", "_work")):
        im.save(ROOT / f"assets/sprites/v3/roj/trap_exorcism_bell{s}.png", optimize=True)
    preview(ims, dst)
