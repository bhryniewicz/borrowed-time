#!/usr/bin/env python3
"""pack.py <raw> <kat. narzedzi: skora.py> <panel_bazowy.png> -> statyczna, _spin (6), _win (6). Skora panelu wg ANALIZA.md."""
import sys; from pathlib import Path
import numpy as np; from PIL import Image; from scipy import ndimage as nd
RAW = Path(sys.argv[1]); sys.path.insert(0, sys.argv[2]); from skora import *
pan = np.array(Image.open(sys.argv[3]).convert("RGB")).astype(int)
OUT = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"; N = "reel_left_pipes_e"
hx = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
R = [hx(h) for h in RAMP]; G1, G2 = hx("4f7751"), hx("71b071")
RED = [hx(h) for h in ("0d0c0f", "2a1517", "3a1416", "6e1719", "ac1717")]
yy, xx = np.mgrid[0:H, 0:W]; g = np.random.default_rng(25)
tex = nd.gaussian_filter(g.normal(0, 1, (H, W)), 1.6); tex /= tex.std()      # stala faktura szkla, plynu, pary
roll = lambda a, dy, dx: np.roll(np.roll(a, dy, 0), dx, 1)
GAIN = {1: 5, 2: 9, 3: 16, 6: 9, 7: 3, 8: -9}


def layer(n):
    I = lambda k: np.asarray(Image.open(RAW / f"{n}_{k}.png")).astype(np.float32)
    i = I("id"); a = i[..., 3] > 128; p = np.where(a, np.rint(i[..., 0] / 20), 0).astype(int)
    nn = I("nrm")[..., :3] / 127.5 - 1; z = np.where(a, I("z")[..., 0] / 2.55 - 40, -99)
    # swiatlo z lewej-gory; krzywa wg profilu recepty: 42 / 72 / 54 / 34 / 24
    d = np.clip(nn @ np.array([-.56, .50, .66]), 0, 1); l = np.interp(d, [0, .25, .5, .75, .92, 1], [22, 29, 40, 53, 67, 74])
    for k, v in GAIN.items(): l[p == k] += v
    sh = np.zeros_like(a)                                                    # cien wlasny z mapy wysokosci
    for k in range(2, 26, 2): sh |= roll(z, k, k) - z > k / 4 * 1.0 + 1.5
    l -= 11 * (sh & a)
    seam = a & ((np.abs(roll(z, 4, 0) - z) > 2.2) | (np.abs(roll(z, -4, 0) - z) > 2.2)) & (roll(p, 4, 0) != roll(p, -4, 0))
    l[seam] -= 12
    l[p == 10] = 21; l[p == 5] = 21; l[p == 9] = 16
    return p, l, a


def cells(l, a):
    f = lambda x: np.asarray(Image.fromarray(x.astype(np.float32)).resize((CW, CH), Image.BOX))
    c = f(a * 1.); return f(np.where(a, l, 0)) / np.maximum(c, 1e-4), c > .5


p, l, a = layer("main"); y4, x4 = np.mgrid[0:H * 4, 0:W * 4] / 4
l -= np.clip((y4 - 600) / 300, 0, 1) * 5                                     # dol ciemniejszy, jak dol filara
l[(x4 > 95) & (x4 < 106) & (y4 > 776) & (y4 < 802)] += 15                    # kolnierz przy walutach: maly, bez tego ginie w szczelinie
base = finish(*cells(l, a), seed=7, worn=.022)
part = p[2::4, 2::4]; m = base[..., 3] == 255
glass = nd.binary_opening(part == 5, np.ones((3, 3))) & m; dial = nd.binary_erosion(part == 9) & m
FORB = {"kaptur": (130, 0, 390, 196), "bebny": (108, 240, 412, 576), "licznik": (156, 610, 362, 674), "waluty": (106, 690, 416, 826),
        "zakladki": (104, 802, 418, 1002), "wajcha": (418, 376, 519, 602), "menu": (464, 10, 510, 58), "tabliczki": (130, 196, 390, 240)}
fb = np.zeros((H, W), bool)
for x0, y0, x1, y1 in FORB.values(): fb[y0:y1, x0:x1] = 1
assert not (m & fb).any(), "metal w strefie zakazanej"
# cien na murze: tony muru; na proporcu – ta sama barwa ciemniej; alfa 254, zeby test zgodnosci mierzyl sam metal
s, sc = shadow(pan, m); s &= ~fb; cloth = (pan[..., 0] - pan[..., 1]) > 14; sc = np.where(cloth[..., None], (pan * .68).astype(int), sc)
ragged = nd.distance_transform_edt(~m) > 3.6 + tex * .9; s &= ~ragged | (nd.distance_transform_edt(~m) < 2)
idx = np.abs((pan @ np.array([.2126, .7152, .0722]))[..., None] - LUM[:8]).argmin(-1)
for x, y, n in ((8, 564, 19), (33, 563, 12), (8, 738, 15), (31, 738, 20), (7, 858, 17), (30, 858, 11), (112, 206, 10), (62, 962, 13), (93, 961, 9)):
    for k in range(n):                                                       # zacieki
        for w in range(2 if k < n * .6 else 1):
            q = (y + k, x + w + (k > n * .45))
            if not m[q] and not fb[q]: s[q] = 1; sc[q] = R[max(0, idx[q] - 2)]
back = np.zeros((H, W, 4), np.uint8); back[s, :3] = sc[s]; back[s, 3] = 254

KN = []
for i in range(6):
    _, kl, ka = layer(f"knob{i}"); o = finish(*cells(kl, ka), seed=5, worn=.0); km = o[..., 3] == 255
    lum = o[..., :3] @ np.array([.2126, .7152, .0722]); col = np.array(RED)[np.searchsorted([14, 34, 56, 72], lum)]
    KN.append((km, col))
kuni = np.any([k[0] for k in KN], 0)
GX, GT, GB = 22, 309, 474                                                    # szklo: os, gora, dol


ARC = np.sqrt(np.clip(1 - ((xx - GX) / 11.5) ** 2, 0, 1)) * 3.2                 # luk: patrzymy lekko z gory, jak na obrecze


def frame(k=0, level=.27, bub=0., steam=0., t=0., needle=-.9, glow=0):
    f = back.copy(); f[m] = base[m]
    # SZKLO: ciemne wnetrze, polki destylacyjne, plyn; zielen tylko w pasie pod lustrem
    d = xx - GX; top = GB - level * (GB - GT); wave = np.rint(np.sin(d / 4 + bub * 6.28) * 1.2) if steam else 0
    c = np.where((tex > .9)[..., None], R[2], R[1]); c[(d < -8) & (tex > -.9)] = R[4]; c[d > 8] = R[0]
    depth = yy - (top + wave + ARC - 2); liq = depth >= 0
    body = np.where((tex > -.2)[..., None], R[6], R[5]); body[d + tex > 4] = R[5]; body[d + tex * .6 > 8] = R[3]; body[d < -9] = R[5]
    c[liq] = body[liq]
    ln = 24 + 8 * glow; band = liq & (np.abs(d) < 9) & ((depth < ln * .6) | ((depth < ln + 6) & (tex > (depth - ln * .8) / 5))); c[band] = G1; c[band & (d > 6.5 + tex * .5) & (depth > 3)] = R[4]
    c[liq & (depth < 1.8) & (np.abs(d) < 9)] = G2; c[(depth < -2) & (depth > -3.5) & (np.abs(d) < 8) & (tex > -.6)] = R[5]
    for bx, off in ((-4, 0.), (3, .4), (-1, .7)):
        by = GB - ((off + bub) % 1) * (GB - top - 8) - 4
        c[liq & (np.abs(xx - GX - bx) <= 1) & (np.abs(yy - by) <= 1)] = G1
    for sy in (334, 391, 447):
        q = np.rint(yy - sy - ARC); c[(q >= 0) & (q <= 1) & (np.abs(d) < 10) & (tex > -1.2)] = R[6]; c[q == 2] = R[1]
    c[(d >= -8) & (d <= -7) & (tex > -.35)] = R[7]                           # odblask szkla
    lg = nd.binary_dilation(~glass & m, iterations=1) & (tex > -.8); c[roll(lg, 3, 1) & ~liq] = R[0]     # cien obreczy i pretow
    c[(np.abs(d - 9) < 1) & (tex > .1) & (yy < top)] = R[5]
    dome = yy - (GT + 1 + (np.abs(d) / 11.5) ** 2.5 * 11); c[dome < 0] = R[0]; c[(dome >= 0) & (dome < 1.6) & (tex > -1.1)] = R[6]  # sklepiona gora szkla
    f[glass, :3] = c[glass]
    # MANOMETR
    dx, dy = xx - 78, yy - 924; r = np.hypot(dx, dy); e = np.full((H, W, 3), R[2]); an = np.arctan2(dx, -dy)
    e[(r > 6) & (r < 8.6) & (np.abs((an * 1.9) % 1.2) < .35) & (dy < 4)] = R[7]
    e[(np.abs(dx * np.cos(needle) + dy * np.sin(needle)) < 1) & (dx * np.sin(needle) - dy * np.cos(needle) > -1) & (r < 7)] = R[8]; e[r < 1.8] = R[7]
    f[dial, :3] = e[dial]
    # MOTYLEK z cieniem na korpusie
    km, col = KN[k]; ks = roll(km, 3, 2) & m & ~km; f[ks, :3] = RGB[np.clip(np.abs(f[ks, :3].astype(int) @ np.array([.2126, .7152, .0722])[:, None] - LUM[:8]).argmin(-1) - 2, 0, 7)]
    f[km, :3] = col[km]; f[km, 3] = 255
    hb = np.hypot(xx - 20, yy - 594); f[hb < 3.6, :3] = R[1]; f[hb < 2.6, :3] = R[7]; f[(hb < 2.6) & (yy > 594), :3] = R[5]
    # PARA z zaworka: krotka, w tonach muru
    if steam:
        for j in range(3):
            u = (t + j / 3) % 1; cx, cy = 5 + 5 * u + 2 * np.sin(u * 6), 233 - (18 + 8 * steam) * u; rad = (2.2 + 4.5 * u) * steam
            q = np.hypot(xx - cx, yy - cy) + tex * 1.3 * (0.5 + u); on = (q < rad) & ~m & (tex > -1.4 + 1.9 * u)
            f[on] = (*R[6], 255); f[on & (q < rad * .5) & (u < .6)] = (*R[7], 255)
    return f


SPIN = [dict(k=i, level=v, bub=i / 6, steam=s, t=i / 6, needle=n) for i, (v, s, n) in enumerate(zip((.27, .42, .54, .60, .53, .43), (0, .7, .9, 1, .9, .7), (-.9, -.5, 0, .35, 0, -.5)))]
WIN = [dict(k=0, level=v, bub=i / 6, steam=s, t=i / 6, needle=n, glow=w) for i, (v, s, n, w) in enumerate(zip((.27, .55, .80, .92, .58, .43), (0, 1.1, 1.4, 1.4, 1.1, .8), (-.9, .2, 1., 1.25, .7, -.2), (0, .5, 1, 1, .5, 0)))]
if __name__ == "__main__":
    b = frame(); Image.fromarray(b).save(OUT / f"{N}.png", optimize=True)
    for n, q in (("spin", SPIN), ("win", WIN)):
        fr = [frame(**x) for x in q]; assert np.array_equal(fr[0], b)
        Image.fromarray(np.concatenate(fr, 1)).save(OUT / f"{N}_{n}.png", optimize=True)
        z = np.stack(fr).astype(int); ch = (z != z[0]).any((0, 3)); assert not (ch & fb).any()
        far = ch & ~(glass | dial | kuni | nd.binary_dilation(kuni, iterations=5)) & (z[0, ..., 3] == 255)
        ys, xs = np.where(ch); print(n, "zmiana %.2f%% panelu, x %d-%d y %d-%d, ruch na metalu poza czesciami ruchomymi: %d px" % (ch.mean() * 100, xs.min(), xs.max(), ys.min(), ys.max(), far.sum()))
        print("  zielen na klatke px:", [int(((v[..., 1] - v[..., 0] > 14) & (v[..., 3] > 0)).sum()) for v in z])
    al = b[..., 3]; rgb = b[..., :3].astype(int)
    print("pod nakladka: metal %.2f%%, z cieniem %.2f%%" % ((al == 255).mean() * 100, (al > 0).mean() * 100))
    print("zloto:", int(((rgb[..., 0] - rgb[..., 2] > 40) & (rgb[..., 1] - rgb[..., 2] > 20) & (al > 0)).sum()), "px")
    for n, (x0, y0, x1, y1) in FORB.items(): print("strefa", n, int((al[y0:y1, x0:x1] > 0).sum()), "px")
