#!/usr/bin/env python3
"""Surowe rendery -> warstwy pikselowe (komórka 4 px). python3 paint.py <surowe> <katalog wyniku>"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, uniform_filter1d
RAW, OUT = Path(sys.argv[1]), Path(sys.argv[2]); PX, SS = 4, 4
ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
hx = lambda n: np.array([int(TOK[n][i:i + 2], 16) for i in (1, 3, 5)], float) / 255
mix = lambda a, b, t: a * (1 - t) + b * t
def ramp(*names, k=2):
    c = [hx(n) for n in names]
    return [mix(a, b, i / k) for a, b in zip(c, c[1:]) for i in range(k)] + [c[-1]]
NEU = ramp("void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light", "steel-dark", "steel")
GRN = ramp("void", "grace-dark", "grace", k=4) + [mix(hx("grace"), hx("bone"), t) for t in (.3, .6)]
RED = ramp("void-deep", "scab-deep", "scab-dark", "scab", "blood", "alarm") + [mix(hx("alarm"), hx("bone"), t) for t in (.25, .55)]
FLE = ramp("scab-deep", "flesh-dark", "flesh", "bone-shade", "bone", k=3)
TINT = [mix(n, hx(c), t) for n in ramp("void", "wall-seam", "panel", "ash-light") for c in ("scab", "grace-dark") for t in (.15, .32, .52)]
PAL = np.array(NEU + GRN + RED + FLE + TINT)
def lab(c):
    c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4) @ np.array([[.4124, .2126, .0193], [.3576, .7152, .1192], [.1805, .0722, .9505]]) / [.9505, 1, 1.089]
    f = np.where(c > .008856, np.cbrt(np.clip(c, 1e-9, None)), 7.787 * c + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)
PL = lab(PAL); PALE = np.array([i for i, c in enumerate(PAL) if not (c[0] > .55 and c[0] - c[1] > .3)])   # bez różu i alarmu (biuro)
def quant(c, dith=0.0, use=slice(None)):
    h, w = c.shape[:2]; c = c * (1 + dith * (np.tile([[-1, .33], [1, -.33]], (h // 2 + 1, w // 2 + 1))[:h, :w, None]))
    f = lab(np.clip(c, 0, 1)).reshape(-1, 3); return PAL[use][((f[:, None] - PL[use][None]) ** 2).sum(-1).argmin(1)].reshape(c.shape)
BAY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16
def step_alpha(a, n=8):
    h, w = a.shape; t = np.tile(BAY, (h // 4 + 1, w // 4 + 1))[:h, :w]; return np.floor(np.clip(a, 0, 1) * n + t) / n
def cells(k):
    f = lambda p: np.asarray(Image.open(RAW / f"{k}_{p}.png").convert("RGBA"), float) / 255
    c, d = f("c"), f("d"); h, w = c.shape[0] // SS, c.shape[1] // SS; b = lambda a: a.reshape(h, SS, w, SS, -1).swapaxes(1, 2).reshape(h, w, SS * SS, -1)
    c, d = b(c), b(d); al = c[..., 3].mean(-1); rgb = (c[..., :3] * c[..., 3:]).sum(2) / np.maximum(c[..., 3:].sum(2), 1e-6)
    z = np.round(d[..., 0] * 255) + d[..., 1] - 100; z = np.median(np.where(d[..., 3] > .5, z, -100), -1); return rgb, al, z
def ink(c, z, tile=False, thr=2.2, k=.45):
    """kreska: komórka tuż pod wyższą krawędzią ciemnieje"""
    m = np.zeros(z.shape, bool)
    for ax, sh in ((0, 1), (0, -1), (1, 1), (1, -1)):
        q = np.roll(z, sh, ax)
        if not (tile and ax == 0):
            i = [slice(None)] * 2; i[ax] = 0 if sh > 0 else -1; q[tuple(i)] = z[tuple(i)]
        m |= q - z > thr
    return np.where(m[..., None], c * k, c)
def grade(c, gain, gam=1.15, sat=1.0):
    l = c.mean(-1, keepdims=True); return np.clip(l + (c - l) * sat, 0, None) ** gam * gain
def save(name, rgb, a=None):
    im = np.dstack([rgb, np.ones(rgb.shape[:2]) if a is None else a]); im = (np.clip(im, 0, 1) * 255).round().astype(np.uint8)
    im[im[..., 3] == 0] = 0; im = Image.fromarray(im if a is not None else im[..., :3]); im = im.resize((im.width * PX, im.height * PX), Image.NEAREST)
    im.save(OUT / f"trans_floor_shaft_{name}.png", optimize=True); print(name, im.size)
def contour(rgb, on, tile=False):
    p = np.pad(on, 1, mode="constant");
    if tile: p[0], p[-1] = p[-2], p[1]
    o = ~on & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]); return np.where(o[..., None], hx("void-deep"), rgb), on | o

# ---- ściana ----
c, _, z = cells("wall"); H, W = z.shape; x = np.abs(np.arange(W) - W / 2 + .5)
c = ink(c, z, True, 1.6, .5); g = grade(c, 1.32, 1.35, 1.15)
fall = np.interp(x, [0, 100, 112, 170, 240], [.86, .74, .50, .62, .40])        # róg szybu tonie, ściany boczne gasną ku widzowi
g *= fall[None, :, None]; save("wall", quant(g, .04))
b = .55 * uniform_filter1d(g, 45, 0, mode="wrap") + .45 * uniform_filter1d(g, 17, 0, mode="wrap"); save("wall_fast", quant(b, .04))
# ---- liny, przeciwwaga, dźwigar ----
for k, gain, tile in (("ropes", 1.15, True), ("ropes_cw", 1.05, True), ("counterweight", 1.75, False), ("beam", .62, False)):
    c, a, z = cells(k); on = a > .5; q = quant(grade(ink(c, z, tile, 1.6, .5), gain, 1.12, 1.1)); q, on = contour(q, on, tile); save(k, q, on * 1.0)
# ---- okna ----
OW, OS, OY, CY = 34, 30, -52, 18
for k, hue in (("a", hx("grace")), ("b", hx("alarm")), ("c", mix(hx("bone-shade"), hx("flesh"), .4))):
    c, a, z = cells("window_" + k); H, W = z.shape; X, Y = np.meshgrid(np.arange(W) - W / 2 + .5, CY + H / 2 - np.arange(H) - .5)
    arch = lambda w: (np.abs(X) <= w) & (Y >= OY) & ((Y <= OS) | (X ** 2 + (Y - OS) ** 2 <= w * w))
    on = (arch(OW + 9) | (z > 2.5)) & (a > .5); hole = arch(OW) & (z < 1)
    frame = on & ~arch(OW + .5); c = np.where((frame & (z < 2.5))[..., None], hx("void-deep"), c)
    c = np.where(hole[..., None], ink(c, z, False, 12, .72), ink(c, z, False, 2.2, .5)); lum = c.mean(-1); hot = gaussian_filter(np.where(hole, np.clip(lum - .45, 0, 1), 0), 3)
    g = np.where(hole[..., None], grade(c, 1.12, 1.35, 1.15) + hot[..., None] * hue * .5, grade(c, 1.35, 1.2, 1.1))
    d = distance_transform_edt(~arch(OW)); rim = np.exp(-d / 5) * ~arch(OW); g = np.where(on[..., None] & ~hole[..., None], g * (1 + rim[..., None] * hue * 1.6) + rim[..., None] * hue * .10, g)
    q, solid = contour(quant(g, 0, PALE if k == "c" else slice(None)), on)
    edge = np.clip(np.minimum(np.minimum(np.arange(W), W - 1 - np.arange(W))[None], np.minimum(np.arange(H), H - 1 - np.arange(H))[:, None]) / 14, 0, 1)
    spill = step_alpha(.50 * np.exp(-np.maximum(d - 9, 0) / 17) * edge, 12); col = quant(np.broadcast_to(hue * .8, c.shape))
    save("window_" + k, np.where(solid[..., None], q, col), np.where(solid, 1, spill))
# ---- smuga światła (biel; barwę daje modulate) i winiety ----
yy, xx = np.mgrid[0:120, 0:480]; a = np.exp(-((yy - 59.5) / 24) ** 2) * np.clip(1 - np.abs(yy - 59.5) / 60, 0, 1) * np.exp(-((xx - 239.5) / 105) ** 2); save("sweep", np.ones((120, 480, 3)), step_alpha(a * .34, 14))
for name, W in (("vignette", 480), ("vignette_field", 351)):
    yy, xx = np.mgrid[0:270, 0:W]; u, v = (xx + .5) / W * 2 - 1, (yy + .5) / 135 - 1
    a = np.clip((np.hypot(u * .86, v * .92) - .58) / .78, 0, 1) ** 1.3 + np.clip((np.abs(v) - .66) / .34, 0, 1) ** 1.6 * .75; save(name, np.broadcast_to(hx("void-deep"), (270, W, 3)), step_alpha(np.clip(a, 0, .96), 16))
