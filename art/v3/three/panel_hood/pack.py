#!/usr/bin/env python3
"""Pakowanie kaptura i lampek panelu: surowe warstwy (render.mjs --out=RAW) → assets/ui/side_panel/hood/.

Użycie: python3 pack.py RAW [--lampki]  (--lampki: tylko lampki)
hood_a.png   – gładki render (×2, display_scale 0.5), z wnęką zakrywającą dawną czaszkę ramy i cieniem na kamieniu
hood_b.png   – ten sam render na siatce 2 px panelu i rampie kamienia ramy (×1)
hood_fx.png  – mapa światła (×2): R pustka/mgła, G podszewka i rąbek, B krawędź kaptura + aureola
lamp_off.png, lamp_<white|red|green>_on.png – lampki licznika (72×72 = 24 px panelu ×3, lampka 12 px w środku; „on” z poświatą)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/ui/side_panel/hood"
FRAME = ROOT / "assets/ui/side_panel/v6/side-panel-top.png"
X, Y, W, H = 160, 40, 200, 160  # kadr w px panelu
BOTTOM = 156  # kadr kończy się na nadprożu (px kadru)
CELL = 2  # wariant B: piksel panelu
RAMP = ["0d0c0f", "141317", "1b1a1d", "201f24", "24232a", "2c2b37", "353441", "4b4a5a"]


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def blur(a, r):
    """Gauss rozdzielny; brzeg powtórzony (dół kadru nie ciemnieje)."""
    n = int(r * 3)
    k = np.exp(-0.5 * (np.arange(-n, n + 1) / r) ** 2)
    k /= k.sum()
    for ax in (0, 1):
        pad = [(0, 0), (0, 0)]
        pad[ax] = (n, n)
        a = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), ax, np.pad(a, pad, "edge"))
    return a


def load(raw, n, size):
    im = Image.open(raw / f"{n}.png").convert("RGBA")
    a = np.array(im).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    ch = [np.array(Image.fromarray(a[..., k]).resize(size, Image.BOX)) for k in range(4)]
    return np.stack(ch, -1)


def close(a, r):
    """Domknięcie szczelin w masce (styk podszewki z pustką)."""
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return np.array(im.filter(ImageFilter.MaxFilter(r)).filter(ImageFilter.MinFilter(r))) / 255


def niche(k):
    """Dawna czaszka zamalowana ciemną wnęką (szum z tła ramy); alfa miękka na brzegu."""
    yy, xx = np.mgrid[0:H * k, 0:W * k] / k
    fr = np.array(Image.open(FRAME).convert("RGB")).astype(float)
    src = fr[8:8 + 56, 4:4 + 56]  # gładki mur ramy – faktura
    tex = np.tile(src - src.mean((0, 1)), (4, 4, 1))[:H, :W]
    tex = np.repeat(np.repeat(tex, k, 0), k, 1)
    col = hexc("141317") + tex * 0.55 + (yy / H)[..., None] * -3
    d = np.hypot((xx - 100) / 51, (yy - 78) / 61)
    return np.clip(col, 6, 60), np.clip((1.04 - d) / 0.08, 0, 1)


def base(raw, k):
    im = load(raw, "hood_base", (W * k, H * k))
    m = im[..., 3]
    rgb = np.where(m[..., None] > 1e-3, im[..., :3] / np.maximum(m[..., None], 1e-3), 0) * 255
    # otwór: pustka twarzy – podszewka prawie czarna, gaśnie w głąb
    yy, xx = np.mgrid[0:H * k, 0:W * k] / k
    op = load(raw, "hood_void", (W * k, H * k))[..., :3].mean(-1)
    deep = 0.10 + 0.55 * np.clip((np.hypot((xx - 100) / 31, (yy - 82) / 40) - 0.62) / 0.38, 0, 1) ** 1.5
    grey = rgb.mean(-1, keepdims=True)
    rgb = (grey + (rgb - grey) * 0.6) * 0.74  # kaptur czarny: ciemniej i bez fioletu, rąbki zostają
    rgb = rgb * (1 - op * (1 - deep))[..., None]
    m = m * (yy < BOTTOM)
    col, na = niche(k)
    sh = np.clip(np.pad(blur(m, 5 * k), ((3 * k, 0), (0, 0)))[:-3 * k] * 0.85, 0, 1)  # cień na kamieniu
    ba = 1 - (1 - na) * (1 - sh)
    bc = col * (na * (1 - sh))[..., None] / np.maximum(ba, 1e-4)[..., None]
    ba = ba * (yy < BOTTOM)
    a = m + ba * (1 - m)
    out = (rgb * m[..., None] + bc * (ba * (1 - m))[..., None]) / np.maximum(a, 1e-4)[..., None]
    return out, a, m


def save(arr, a, name):
    im = np.dstack([np.clip(arr, 0, 255), np.clip(a, 0, 1) * 255]).round().astype(np.uint8)
    Image.fromarray(im).save(OUT / name, optimize=True)


def main():
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    if "--lampki" in sys.argv:
        lamps(raw)
        return
    c, a, m = base(raw, 2)
    save(c, a, "hood_a.png")

    # B: komórka 2 px, rampa kamienia; jasność lekko podbita, żeby fałdy przeszły przez próg
    c1, _, m1 = base(raw, 1)
    cell = lambda z: z.reshape(H // CELL, CELL, W // CELL, CELL, -1).mean((1, 3))
    lo, ma = cell(c1), cell(m1)[..., 0]
    ramp = np.stack([hexc(h) for h in RAMP])
    lum = lo.mean(-1)
    rl = ramp.mean(-1)
    lv = np.where(ma > 0.5, np.clip((lum - 6) * 1.35 + 6, 0, 80), lum)
    q = ramp[np.abs(lv[..., None] - rl).argmin(-1)]
    solid = ma > 0.5
    edge = solid & ~(np.roll(solid, 1, 0) & np.roll(solid, -1, 0) & np.roll(solid, 1, 1) & np.roll(solid, -1, 1))
    edge[-1] = False
    near = q.mean(-1) < rl[4]
    low = np.arange(H // CELL)[:, None] * CELL > 92  # barki: cały brzeg czarny, bez pojedynczych jasnych pikseli
    q[edge & (near | low)] = ramp[0]
    d = np.hypot((np.arange(W // CELL) * CELL + 1 - 100) / 51, ((np.arange(H // CELL) * CELL + 1 - 78) / 61)[:, None])
    alpha = np.where(solid | (d < 1), 1.0, 0.0)
    up = lambda z: np.repeat(np.repeat(z, CELL, 0), CELL, 1)
    save(up(q), up(alpha), "hood_b.png")

    # mapa światła
    k = 2
    s = (W * k, H * k)
    lum = lambda n: load(raw, n, s)[..., :3].mean(-1)
    void, inner, edge = close(lum("hood_void"), 9), lum("hood_inner"), lum("hood_edge")
    yy, xx = np.mgrid[0:H * k, 0:W * k] / k
    # mgła: najjaśniejsza w głębi, gaśnie ku rąbkowi
    e = np.exp(-((np.abs(xx - 100) / 21) ** 2.4 + (np.abs(yy - 90) / 29) ** 2.4))
    opening = np.clip(blur(void, 0.6 * k), 0, 1)
    r = opening * np.clip(0.10 + 0.90 * e, 0, 1)
    g = inner * (1 - opening) * np.clip(1.25 - np.hypot(xx - 100, (yy - 84) * 0.85) / 62, 0, 1)
    halo = np.clip(blur(m, 5 * k) * 0.9 + blur(m, 13 * k) * 0.9, 0, 1) * (1 - m)
    fade = np.clip((152 - yy) / 40, 0, 1) * np.clip(yy / 14, 0, 1)
    g *= fade
    b = (edge * (1 - opening) * 0.75 + halo * 0.55) * fade * np.clip(1.5 - np.abs(xx - 100) / 78, 0, 1)
    Image.fromarray((np.dstack([r, np.clip(g, 0, 1), np.clip(b, 0, 1)]) * 255).round().astype(np.uint8)) \
        .save(OUT / "hood_fx.png", optimize=True)

    lamps(raw)


def lamps(raw):
    for n in ("off", "white_on", "red_on", "green_on"):
        im = load(raw, f"lamp_{n}", (72, 72))
        al = im[..., 3]
        rgb = im[..., :3] / np.maximum(al, 1e-3)[..., None] * 255
        if n != "off":
            tint = rgb[30:42, 30:42].mean((0, 1))
            yy, xx = np.mgrid[0:72, 0:72] - 35.5
            gl = np.clip(1 - np.hypot(xx, yy) / 35.5, 0, 1) ** 2.2 * 0.7
            aa = al + gl * (1 - al)
            rgb = (rgb * al[..., None] + tint * (gl * (1 - al))[..., None]) / np.maximum(aa, 1e-3)[..., None]
            al = aa
        save(rgb, al, f"lamp_{n}.png")


if __name__ == "__main__":
    main()
