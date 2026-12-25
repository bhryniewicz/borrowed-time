#!/usr/bin/env python3
"""python3 pack.py <raw> – id + normalne -> komórki 2 px w tonach palety -> assets/sprites/v3/roj/reel_pipes_ring_*.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
OUT, PX, K = ROOT / "assets/sprites/v3/roj", 2, 4
W, H, w, h = 519, 1080, 260, 540
CX, CY, R = 258, 402, 266
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
mix = lambda a, b, t: (C[a] * (1 - t) + C[b] * t).round()
C["hi"], C["glint"] = mix("ash-light", "bone", .18), mix("ash-light", "bone", .52)
C["red-lo"] = mix("scab", "blood", .5)
IRON = ["iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light", "hi", "glint"]
RED = ["scab-deep", "scab-dark", "scab", "red-lo", "blood", "alarm"]
RAMP = {2: IRON, 3: IRON, 4: IRON[2:], 5: RED, 6: IRON[1:], 7: IRON[:7], 8: IRON, 9: IRON[:7]}
yy, xx = np.mgrid[0:h, 0:w] * PX + 1.0
ang, rr = np.degrees(np.arctan2(yy - CY, xx - CX)), np.hypot(xx - CX, yy - CY)
BAYER = np.tile(np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47, (h // 4 + 1, w // 4 + 1))[:h, :w]
rng = np.random.default_rng(5)
GR = np.asarray(Image.fromarray((rng.random((h // 3 + 1, w // 3 + 1)) * 255).astype(np.uint8)).resize((w + 2, h + 2), Image.BILINEAR))[:h, :w] / 255 - .5


def keep():
    """Czego nie wolno zakryć: krąg, zegar, świece, półki, skrzynia i drążek wajchy, stawki, waluty, ołtarz."""
    im = Image.new("L", (520, H))
    d = ImageDraw.Draw(im)
    a = np.radians(np.arange(24) * 15 + 7.5)
    ring = [(CX + 253.5 * np.cos(t), CY + 253.5 * np.sin(t)) for t in a]
    d.polygon(ring, fill=255)
    d.polygon([(153, 598), (367, 598), (367, 665), (351, 684), (168, 684), (153, 665)], fill=255)
    for b in ((6, 588, 28, 668), (28, 610, 52, 668), (54, 624, 76, 668), (0, 665, 83, 692), (8, 692, 79, 812),
              (443, 620, 464, 668), (465, 608, 490, 668), (490, 590, 519, 668), (430, 664, 519, 692),
              (0, 0, 106, 219), (412, 0, 519, 219), (96, 676, 424, 704), (95, 704, 426, 792), (0, 812, 519, 1080)):
        d.rectangle(b, fill=255)
    d.polygon([(420, 380), (420, 588), (446, 596), (454, 585), (480, 581), (484, 566), (502, 562), (518, 480), (518, 380)], fill=255)
    m = np.asarray(im).reshape(h, 2, w, 2).max((1, 3)) > 0
    r = Image.new("L", (520, H))
    ImageDraw.Draw(r).polygon(ring, fill=255)
    return m, np.asarray(r)[::2, ::2] > 0


KEEP, RING = keep()


def roll(a, dx, dy):
    return np.roll(a, (dy, dx), (0, 1))


def grid(raw, i, p):
    return np.asarray(Image.open(raw / f"c_{p}_{i}.png").convert("RGBA")).astype(float).reshape(h, K, w, K, 4).swapaxes(1, 2).reshape(h, w, 16, 4)


def steam(t, power):
    """Dwie stróżki pary (złącza: lewy kołnierz, kolano wajchy); t = faza 0–1, pętla bez szwu."""
    al, tone = np.zeros((h, w)), np.zeros((h, w))
    for n, (x, y, vx, vy) in enumerate(((27, 541, -9, 30), (450, 603, 40, -8))):
        for j in range(3):
            u = (t + j / 3) % 1
            px, py, r = x + vx * u, y + vy * u - 9 * u * u, 5 + 10 * u
            q = np.hypot(xx - px, (yy - py)) / r * (1 + .16 * np.sin(np.arctan2(yy - py, xx - px) * 3 + j * 2.1 + n))
            k = np.clip(1.2 - q, 0, 1) * min(1, u * 6) * (1 - u) ** .7 * power
            tone = np.where(k > al, .5 - ((xx - px) + (yy - py)) / r * .3, tone)
            al = np.maximum(al, k)
    a = np.select([al + BAYER * .1 > .55, al + BAYER * .1 > .28, al + BAYER * .1 > .12], [.8, .52, .26], 0)
    col = np.array([mix("ash-light", "bone", t_) for t_ in (.2, .42, .66)])[np.clip(tone * 3, 0, 2).astype(int)]
    a[KEEP] = 0
    return col, a


def glass(out, on, fill, t):
    """Wziernik: zielona ektoplazma płynie od trójnika w stronę zaworu; bąble wzdłuż łuku."""
    s, v = (124 - ang) / 9, rr - R                         # s 0–1 wzdłuż szkła, v w poprzek (+ na zewnątrz)
    out[on] = C["iron-shadow"]
    wet = on & (s < fill) & (np.abs(v) < 6.5)
    out[wet] = mix("grace-dark", "grace", .3)
    out[wet & (v > 2.5)] = C["grace-dark"]
    out[on & (np.abs(v) >= 6.5)] = C["ash-light"]          # ścianka szkła
    for j in range(4):
        u, o = (t + j / 4) % 1, (-3, 2, -1, 4)[j]
        a, r = np.radians(124 - 9 * u), R + o
        b = (np.abs(xx - CX - r * np.cos(a)) < (2, 1.01)[j % 2]) & (np.abs(yy - CY - r * np.sin(a)) < (2, 1.01)[j % 2])
        out[wet & b] = mix("grace", "bone", .6)
    shine = on & (np.abs(v + 4) < 1.1) & (np.abs(s - .45) < .34)
    out[shine] = mix("grace", "bone", .8) if fill else C["hi"]


def frame(raw, i, fill, t, power):
    idg, nr = grid(raw, i, "id"), grid(raw, i, "nrm")[..., :3] / 127.5 - 1
    ids = np.where(idg[..., 3] > 200, idg[..., 0], 0).astype(int)
    cnt = np.stack([(ids == k).sum(-1) * (1.4 if k in (4, 5) else 1) for k in range(10)], -1)
    part = cnt.argmax(-1)
    same = ids == part[..., None]
    n = (nr * same[..., None]).sum(2) / np.maximum(same.sum(-1), 1)[..., None]
    z = (idg[..., 1] * same).sum(-1) / np.maximum(same.sum(-1), 1) * 120 / 255
    L = np.array([-.55, .62, .56]) / np.linalg.norm([-.55, .62, .56])
    lum = np.clip(n @ L, 0, 1)
    # rura na łuku: ton z przekroju (pas światła wzdłuż całego biegu, także tam, gdzie światło pada wzdłuż osi)
    ur = np.stack([np.cos(np.radians(ang)), -np.sin(np.radians(ang))], -1)
    q, c = (n[..., :2] * ur).sum(-1), .42 * np.tanh(2.5 * (ur @ L[:2]))
    band = .37 + .78 * np.exp(-((q - c) / .27) ** 2) - .62 * np.clip(np.abs(q - c) - .5, 0, 1)
    arcm = np.isin(part, (2, 3, 8)) & (rr > 240) & (rr < 285) & ~((np.abs(xx - 88) < 12) & (yy > 622))
    band[part == 3] = np.clip(band[part == 3] + .16, 0, 1)      # kołnierze jaśniejsze od rury
    lum = np.where(arcm, band * .88 + lum * .12, lum)
    on = part > 0
    out, al = np.zeros((h, w, 3)), np.zeros((h, w))
    # cień na murze (światło z lewej-góry), dwa stopnie
    for dx, dy, a in ((4, 6, .38), (3, 4, .62)):
        al[roll(on, dx, dy)] = a
    out[:] = C["void-deep"]
    rim = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        rim |= roll(on, dx, dy) & ~on
    al[rim | on] = 1
    shade = roll(RING, 3, 4) & ~RING                       # krąg rzuca cień na rurę, która biegnie za nim
    for k, ramp in RAMP.items():
        m = part == k
        v = .08 + lum * .86 + GR * (.16 if k != 5 else .08) + (shade & (k != 5)) * -.13
        r = np.array([C[c] for c in ramp])
        out[m] = r[(np.clip(v, 0, .999) * len(ramp)).astype(int)][m]
    glass(out, part == 1, fill, t)
    line = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = roll(part, dx, dy), roll(z, dx, dy)
        line |= (q != part) & (q > 0) & (zq > z + 1.2) & (q != 4) & (part != 4)
        line |= (q == 4) & (part != 4) & ((dx, dy) in ((1, 0), (0, 1)))
    out[line & on & (part != 5)] = C["void-deep"]
    # zielony odblask świec na dolnych partiach rur
    for cx, cy in ((64, 632), (452, 628)):
        g = np.clip(1 - np.hypot(xx - cx, yy - cy) / 62, 0, 1)[..., None] * .16
        m = on & np.isin(part, (2, 3, 7, 8, 9))
        out[m] = (out * (1 - g) + C["grace-dark"] * g)[m].round()
    al[KEEP] = 0
    solid = on & ~KEEP
    if power:
        c, a = steam(t, power)
        na = a + al * (1 - a)
        out = np.where(na[..., None] > 0, (c * a[..., None] + out * (al * (1 - a))[..., None]) / np.maximum(na, 1e-6)[..., None], 0)
        al = na
    out[al == 0] = 0
    im = np.dstack([out, al * 255]).round().clip(0, 255).astype(np.uint8)
    return Image.fromarray(im).resize((520, H), Image.NEAREST).crop((0, 0, W, H)), solid


def main():
    raw = Path(sys.argv[1])
    have = lambda i: (raw / f"c_id_{i}.png").exists()
    im, solid = frame(raw, 7, 1, 0, 1)
    im.save(OUT / "reel_pipes_ring_battle.png", optimize=True)
    a = np.asarray(im)[..., 3]
    print(f"bryły {solid.mean():.1%} panelu; z cieniem i parą {(a > 0).mean():.1%}; kolizje z KEEP {int((a[::2, ::2] > 0)[KEEP[:, :260]].sum())}")
    if not have(12):
        return
    Image.new("RGBA", (W, H)).save(OUT / "reel_pipes_ring_calm.png", optimize=True)
    tape = Image.new("RGBA", (W * 8, H))
    for i, (f, p) in enumerate(((0, 0), (0, 0), (0, 0), (0, 0), (.3, 0), (.7, .5), (1, .9), (1, 1))):
        tape.paste(frame(raw, i, f, (i - 7) / 6 % 1, p)[0], (W * i, 0))
    tape.save(OUT / "reel_pipes_ring_in.png", optimize=True)
    fr = [frame(raw, 7 if j == 0 else 7 + j, 1, j / 6, 1)[0] for j in range(6)]
    tape = Image.new("RGBA", (W * 6, H))
    for j, f in enumerate(fr):
        tape.paste(f, (W * j, 0))
    tape.save(OUT / "reel_pipes_ring_loop.png", optimize=True)
    st = np.stack([np.asarray(f) for f in fr])
    ch = (st != st[0]).any((0, 3))
    ys, xs = np.nonzero(ch)
    allowed = np.zeros_like(ch)
    for x0, y0, x1, y1 in ((0, 530, 50, 590), (440, 575, 519, 625), (105, 605, 153, 660), (378, 600, 440, 668)):
        allowed[y0:y1, x0:x1] = True
    print(f"pętla: zmienia się {ch.mean():.2%}, poza parą/wziernikiem/zaworem: {int((ch & ~allowed).sum())} px")


main()
