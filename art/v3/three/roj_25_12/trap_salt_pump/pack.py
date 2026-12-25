#!/usr/bin/env python3
"""Pompa Solna: python3 pack.py <surowe> [podglad.png] → assets/sprites/v3/roj/trap_salt_pump{,_work}.png

Render ×8 schodzi do kratki 120×120 (komórka = większość pikseli), tony z ramp złożonych z tokenów, kontur
`void-deep`, plamy kucia i zacieki w kratce, żar i odbite światło soli. Wynik ×2 = 240×240, alfa 0/255.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S, PX = 120, 8, 2


def mix(a, b, t=.5):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark", .45)]
RAMP = {
    "iron": IRON, "dark": [C["void-deep"]] + IRON[:6],
    "tank": IRON[1:] + [mix("ash-light", "flesh-dark", .75)],
    "stone": [C["iron-shadow"], C["pause-stripe"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .6)],
    "wood": [C["iron-shadow"], C["void"], mix("void-2", "scab-deep"), mix("wall-seam", "scab-dark", .4), mix("panel", "scab-dark", .35), mix("ash-light", "scab-dark", .3)],
    "brass": [C["void"], mix("void-2", "gold-dark", .3), mix("panel", "gold-dark", .55), mix("panel", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .5)],
    "salt": [C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"], mix("bone-shade", "bone"), C["bone"]],
    "cross": [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]],
    "cloth": [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab"), C["scab"], mix("scab", "blood")],
    "glow": [C["blood"], C["alarm"], C["alarm"]], "needle": [C["iron-shadow"]], "sigil": [C["scab-deep"]],
}
PARTS = {1: "stone", 2: "stone", 3: "wood", 4: "iron", 5: "tank", 6: "tank", 7: "iron", 8: "cross", 9: "iron", 10: "iron", 11: "brass",
         12: "iron", 13: "iron", 14: "glow", 15: "iron", 16: "cloth", 17: "sigil", 18: "salt", 19: "salt", 20: "cross", 21: "needle",
         22: "iron", 23: "iron", 24: "needle"}
# części zlane z podłożem: bez linii między nimi
FUSED = {(5, 24), (8, 24), (5, 8), (18, 19), (16, 17), (20, 21), (7, 23), (14, 15), (12, 13)}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blocks(a):
    return a.reshape(N, S, N, S, -1).swapaxes(1, 2).reshape(N, N, S * S, -1)


def noise(cx, cy, seed):
    """Gładki szum o oczku cx×cy komórek, -1..1."""
    g = np.random.default_rng(seed).random((N // cy + 3, N // cx + 3)).astype(np.float32)
    im = Image.fromarray(g).resize((g.shape[1] * cx, g.shape[0] * cy), Image.BICUBIC)
    return np.asarray(im)[:N, :N] * 2 - 1


def load(raw, i):
    f = lambda k: blocks(np.asarray(Image.open(raw / f"{k}_{i:03d}.png").convert("RGBA")).astype(float))
    idm, nrm, lit = f("id"), f("nrm"), f("lit")
    ids = np.where(idm[..., 3] > 128, idm[..., 0], 0).astype(int)
    cnt = np.stack([(ids == p).sum(2) for p in range(25)], -1).astype(float)
    cnt[..., 1:] *= 1.0
    for p in (13, 17, 21, 22, 23, 24):                          # drobiazgi nie giną w głosowaniu
        cnt[..., p] *= 1.7
    cnt[..., 0] *= .9
    part = cnt.argmax(-1)
    m = (ids == part[..., None]).astype(float)
    k = np.maximum(m.sum(2), 1)
    avg = lambda a: (a * m).sum(2) / k
    return part, avg(idm[..., 1]) / 255 * 120, avg(lit[..., 0]) / 255, np.stack([avg(nrm[..., c]) / 127.5 - 1 for c in range(3)], -1)


def paint(raw, i):
    part, z, lit, n = load(raw, i)
    on = part > 0
    y, x = np.mgrid[0:N, 0:N]
    metal = np.isin(part, [4, 5, 6, 7, 9, 10, 12, 13, 15])
    v = np.clip(lit * .78 + .30 * np.clip(n @ np.array([-.55, .6, .58]), 0, 1) - .05, 0, 1)
    # zacieki na płaszczu (pionowe), kucie na żelazie, wyszczerbienia kamienia
    v += np.where(part == 5, .10 * noise(3, 22, 5) + .05 * noise(4, 4, 6), 0)
    v += np.where(metal & (part != 5), .07 * noise(4, 3, 7), 0)
    v += np.where(np.isin(part, [1, 2]), .11 * noise(6, 4, 8), 0) + np.where(part == 3, .10 * noise(2, 9, 9), 0)
    v += np.where(np.isin(part, [18]), .22 * np.random.default_rng(3).random((N, N)) - .11, 0)
    v += np.where(part == 19, .28 * (np.random.default_rng(4 + i).random((N, N)) - .5) + .2, 0)
    v = np.where(part == 5, v - .16 * np.clip((y - 62) / 30, 0, 1), v)          # dół zbiornika tonie w cieniu
    v = np.where(part == 6, v * .74, np.where(part == 8, np.maximum(v, .62), v))   # kopuła ciemniejsza, krzyż czysty
    # okap: cień tuż pod częścią wyraźnie bliższą
    for d in (1, 2, 3):
        zq, pq = shift(z, 0, d), shift(part, 0, d)
        v -= np.where((pq > 0) & (pq != part) & (zq - z > 1.2) & ~np.isin(part, [18, 19, 14]) & ~np.isin(pq, [8, 18, 19]), .07, 0)
    rgb = np.zeros((N, N, 3))
    for p in np.unique(part[on]):
        r, m = np.array(RAMP[PARTS[p]]), part == p
        rgb[m] = r[np.clip((v[m] * len(r)).astype(int), 0, len(r) - 1)]
    # fugi bloków podestu
    front = (part == 1)
    y0 = np.where(front.any(1))[0].min() if front.any() else 0
    row = (y - y0) // 7
    seam = front & (((y - y0) % 7 == 6) | ((x + row * 6) % 13 == 0))
    rgb[seam] = C["iron-shadow"]
    # linie między częściami (na dalszej) i jasny brzeg od światła
    ln = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy)
        d = on & (q > 0) & ((q != part) & (zq > z + .3) | (zq > z + 5))
        for a, b in FUSED:
            d &= ~(np.isin(part, [a, b]) & np.isin(q, [a, b])) | (zq > z + 5)
        ln |= d
    ln &= ~np.isin(part, [18, 19])
    solid = on & ~ln
    edge = ~solid
    rim = metal & solid & (shift(edge, 1, 0, True) | shift(edge, 0, 1, True)) & (v > .42)
    rgb[rim] = np.maximum(rgb[rim], mix("ash-light", "flesh-dark", .5))
    riv = (part == 23) & solid & (v > .4)
    rgb[riv] = C["flesh-dark"]
    # żar okienka i odbite światło soli
    g = part == 14
    if g.any():
        gy, gx = y[g].mean(), x[g].mean()
        d = np.hypot(x - gx, (y - gy) * 1.1)
        core = np.clip(1 - d / 5, 0, 1)
        rgb[g] = (C["blood"] + (C["alarm"] - C["blood"]) * (d[g] < (4.5 if i else 3))[:, None])
        hot = g & (d < (2.2 if i else 1.2))
        rgb[hot] = C["alarm"] * .6 + C["gold"] * .4
        rad = 19 if i else 14
        k = np.floor(np.clip(1 - d / rad, 0, 1) * 5) / 5 * (.6 if i else .45)
        k = np.where(solid & ~g & ~np.isin(part, [8, 16]), k, 0)[..., None]
        rgb = rgb * (1 - k) + (C["scab"] * .75 + C["blood"] * .25) * k
    s = part == 19
    if s.any():
        d = np.abs(x - x[s].mean()) + np.clip(y[s].min() - y, 0, None) * 1.5
        k = np.floor(np.clip(1 - d / 22, 0, 1) * 4) / 4 * .22
        k = np.where(solid & np.isin(part, [2, 3, 5, 9]) & (y > y[s].min() - 6), k, 0)[..., None]
        rgb = rgb * (1 - k) + C["flesh-dark"] * k
    rgb[ln] = C["void-deep"]
    out = np.zeros((N, N, 4), np.uint8)
    out[..., :3] = np.clip(np.round(rgb), 0, 255)
    out[..., 3] = on * 255
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((N * PX, N * PX), Image.NEAREST)


def preview(ims, path):
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    a = floor.crop((300, 600, 860, 860))
    b = Image.new("RGBA", a.size, "#1b1a1d")
    for bg in (a, b):
        for j, im in enumerate(ims):
            bg.alpha_composite(im, (20 + j * 275, 10))
    sheet = Image.new("RGBA", (1680, 780 * 2 + 260), "#1b1a1d")
    sheet.paste(b, (0, 0)); sheet.paste(a, (560, 0))
    sheet.paste(b.resize((1680, 780), Image.NEAREST), (0, 260)); sheet.paste(a.resize((1680, 780), Image.NEAREST), (0, 1040))
    sheet.convert("RGB").save(path)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    ims = [paint(raw, i) for i in (0, 1)]
    for im, name in zip(ims, ("trap_salt_pump", "trap_salt_pump_work")):
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size, im.getbbox())
    if len(sys.argv) > 2:
        preview(ims, sys.argv[2])
