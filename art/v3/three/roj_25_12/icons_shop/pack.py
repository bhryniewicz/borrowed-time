#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [podglad.png] -> assets/sprites/v3/roj/icons_shop{,_<nazwa>}.png

Kratka 64×64: część = większość pikseli rendera ×8, ton = skok z rampy materiału (światło z lewej-góry), brzeg od
światła o ton jaśniejszy, od cienia ciemniejszy, kontur 1 px `void`. Tylko tokeny palety, alfa 0/255.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in TOK.items() if v[0] == "#"}
NAMES = ["seal_license", "repair_kit", "salt_bag", "holy_oil", "spare_gear",
         "steam_cell", "ecto_jar", "blueprint", "overtime_pass", "lucky_token"]
N, S = 64, 8
LIGHT = np.array([-.50, .60, .62]) / np.linalg.norm([-.50, .60, .62])
# materiał: cień, półcień, światło, blik (kolejność jak w icons.js)
RAMP = [["void-2", "panel", "ash-light", "flesh-dark"], ["flesh-dark", "flesh", "bone-shade", "bone"],
        ["flesh", "bone-shade", "bone", "bone"], ["ash-light", "flesh-dark", "flesh", "bone-shade"],
        ["scab-dark", "gold-dark", "gold", "bone"], ["scab-dark", "scab", "blood", "alarm"],
        ["grace", "grace", "grace", "bone"], ["void-2"] * 4, ["panel", "ash-light", "flesh", "bone"],
        ["void"] * 4, ["bone"] * 4, ["grace-dark"] * 4, ["scab-dark", "scab", "blood", "bone-shade"],
        ["scab", "blood", "blood", "alarm"], ["panel", "ash-light", "flesh-dark", "bone-shade"]]
FLAT = {8, 10, 11, 12, 14}                                      # bez brzegów i konturu między częściami: wnętrza, tusz, iskra, szkło
NOLINE = {10}
# części o stałym kolorze (numer z icons.js: materiał*16 + część); końcówka 15 = nadruk bez konturu wokół
VAR = {14 * 16 + 12: "alarm", 14 * 16 + 13: "alarm", 14 * 16 + 14: "scab-dark", 5 * 16 + 14: "gold-dark", 5 * 16 + 15: "gold",
       8 * 16 + 1: "ash-light", 8 * 16 + 2: "void-2", 8 * 16 + 13: "panel", 8 * 16 + 15: "void-2"}
PRINTS = {5 * 16 + 14, 8 * 16 + 13, 14 * 16 + 13}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def icon(raw, name):
    im = np.asarray(Image.open(raw / f"{name}_id.png").convert("RGBA")).astype(int)
    nr = np.asarray(Image.open(raw / f"{name}_nrm.png").convert("RGB")).astype(float) / 127.5 - 1
    part, z, n = np.zeros((N, N), int), np.zeros((N, N)), np.zeros((N, N, 3))
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            ids = np.where(im[s][..., 3] > 0, im[s][..., 0], 0).ravel()
            v, c = np.unique(ids, return_counts=True)
            p = part[y, x] = v[c.argmax()]
            if p:
                m = ids == p
                z[y, x] = im[s][..., 1].ravel()[m].mean()
                n[y, x] = nr[s].reshape(-1, 3)[m].mean(0)
    part[[0, -1]] = 0
    part[:, [0, -1]] = 0                                     # miejsce na kontur
    on, mat, lum = part > 0, part // 16, n @ LIGHT
    pr = (part % 16 == 15) | np.isin(part, list(PRINTS))
    ln = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        pq = shift(pr, dx, dy, False)
        ln |= on & (q > 0) & (q != part) & (zq > z + .5) & ~np.isin(mq, list(NOLINE)) & ~np.isin(mat, list(NOLINE)) & ~pq
    solid = on & ~ln
    ton = np.digitize(lum, [.30, .58, .93])
    ton[(mat == 4) & (ton == 0) & (lum > .08)] = 1               # wór: cień tylko na samym spodzie
    edge = ~solid
    hi = (shift(edge, 1, 0, True) | shift(edge, 0, 1, True)) & (lum > .5)
    lo = (shift(edge, -1, 0, True) | shift(edge, 0, -1, True)) & ~hi
    ton = np.clip(ton + hi - lo, 0, 3)
    out = np.zeros((N, N, 4), np.uint8)
    for y, x in zip(*np.nonzero(on)):
        k = mat[y, x]
        t = 1 if k in FLAT else ton[y, x]
        out[y, x] = (*C["void" if ln[y, x] else VAR.get(part[y, x], RAMP[k - 1][t])], 255)
    ring = shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)
    out[ring & ~on] = (*C["void"], 255)
    return Image.fromarray(out)


def shelf(w, h):
    """Półka: deski z ciemnego drewna (tokeny), u dołu blat."""
    im, rng = Image.new("RGB", (w, h), C["scab-deep"]), np.random.default_rng(7)
    a = np.asarray(im).copy()
    for y in range(0, h, 20):
        for _ in range(w // 9):
            x, l = rng.integers(0, w), rng.integers(8, 40)
            a[min(y + rng.integers(2, 19), h - 1), x:x + l] = C[str(rng.choice(["iron-shadow", "scab-dark"]))]
        a[y] = C["void-deep"]
    a[h - 14:] = C["scab-dark"]
    a[h - 14] = C["flesh-dark"]
    a[h - 7:] = C["scab-deep"]
    a[h - 7] = a[h - 1] = C["void-deep"]
    return Image.fromarray(a)


def preview(icons, path):
    """×1: półka, płytki panelu, posadzka; ×3: półka, płytki panelu."""
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB")
    st = np.asarray(Image.open(ROOT / "assets/ui/side_panel/v6/tabs/tab-stones.png").convert("RGBA").crop((0, 0, 88, 129)))
    tile = Image.fromarray(np.vstack([st[:72], st[113:129]]))
    bg = Image.new("RGB", (1360, 1440), C["void"])
    row, floor = shelf(660, 90), shot.crop((330, 640, 990, 720))
    s3 = [shelf(440, 88), shelf(440, 88)]
    for i, ic in enumerate(icons):
        row.paste(ic, (4 + i * 66, 13), ic)
        floor.paste(ic, (4 + i * 66, 8), ic)
        t = tile.copy()
        t.alpha_composite(ic, (12, 12))
        bg.paste(t, (690 + i % 7 * 94, 6 + i // 7 * 92), t)
        s3[i // 5].paste(ic, (12 + i % 5 * 88, 11), ic)
        b = t.resize((264, 264), 0)
        bg.paste(b, (12 + i % 5 * 268, 760 + i // 5 * 270), b)
    bg.paste(row, (12, 6))
    bg.paste(floor, (12, 104))
    for k, s in enumerate(s3):
        bg.paste(s.resize((1320, 264), 0), (12, 204 + k * 270))
    bg.crop((0, 0, 1360, 1300)).save(path)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    icons = [icon(raw, n) for n in NAMES]
    sheet = Image.new("RGBA", (N * len(icons), N))
    for i, (n, ic) in enumerate(zip(NAMES, icons)):
        ic.save(OUT / f"icons_shop_{n}.png", optimize=True)
        sheet.paste(ic, (i * N, 0))
    sheet.save(OUT / "icons_shop.png", optimize=True)
    a = np.asarray(sheet)
    assert {tuple(c) for c in a[a[..., 3] > 0][:, :3].tolist()} <= set(C.values()) and set(np.unique(a[..., 3])) <= {0, 255}
    if len(sys.argv) > 2:
        preview(icons, sys.argv[2])
