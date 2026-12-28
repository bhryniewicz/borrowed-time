#!/usr/bin/env python3
"""Zmiana bohatera, klasa `butcher` (28.12.2026): od pierwszej klatki gaz zasłania cały kadr, potem rzednie i odsłania
postać. Klatki bez three.js, objętość liczona w numpy.

    python3 butcher_gaz.py DIR [--frames=0,8,20] [--bg=stara.png,nowa.png]   → DIR/f_00.npz … (i podgląd DIR/pv_00.png)
    python3 butcher_gaz.py DIR --pack                                       → taśmy w assets/anim/char_enter_3d/

Gęstość = szum 3D wygięty zawirowaniami, światło z góry z lewej. Do HOLD krycie jest pełne, potem gaz znika najpierw na
postaci, najdłużej w lewym dole, gdzie leci z działa na ilustracji. Barwy zmierzone na gazie z ilustracji autora. Układ
danych jak w pack.py (taśma, maska R/G, _path); ilustracja się nie rozpada, więc bez `_id`. Klatki malowane
(malowanie.py), jedna taśma – bez wersji A/B. FIG i `keep` pasują do kadru char_screen_butcher.png; po zmianie kadru policz klatki od nowa."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as nd

N, COLS, W, H = 49, 7, 960, 540
GW, GH, GZ, DZ = 480, 270, 36, 6.0        # siatka objętości; DZ – grubość plastra w pikselach siatki
FIG = np.array([335.0, 150.0])            # środek postaci – tu gaz rzednie najpierw
HOLD = 15                                 # do tej klatki gaz zasłania cały kadr; hit_frame we wpisie manifestu
FLOW = (4.2, 1.6)                         # ruch kłębów w lewo i w górę (piksele siatki na klatkę)
RELIEF = 6.0                              # siła bryły kłębów
DARK, LIGHT = 26, 88                      # jasność cienia i zakres światła gazu
RAMP = np.array([(0, 22, 26, 28), (56, 50, 58, 56), (74, 64, 78, 70), (92, 78, 99, 84), (109, 93, 118, 97),
                 (125, 111, 136, 110), (160, 146, 174, 138)], np.float32)  # jasność → RGB gazu


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise3(seed, n=96):
    """Kafelkujący się szum 3D (fbm z odwróconym |x| – „kalafior” kłębów), 0…1."""
    r, v, amp = np.random.default_rng(seed), 0, 1.0
    for cells in (4, 8, 16, 32):
        g = r.standard_normal((cells,) * 3)
        k = nd.zoom(np.pad(g, 3, mode="wrap"), n / cells, order=3, grid_mode=True, mode="nearest")
        o = 3 * n // cells
        k = k[o:o + n, o:o + n, o:o + n]
        v = v + amp * (1 - np.abs(k) * 1.5)
        amp *= 0.55
    return ((v - v.min()) / (v.max() - v.min())).astype(np.float32)


_n = {}


def gas(f):
    """Barwa gazu (premultiplied, 0–255) i krycie w GW × GH."""
    if not _n:
        _n.update(a=noise3(1), b=noise3(2), c=noise3(3))
    zz, yy, xx = np.mgrid[0:GZ, 0:GH, 0:GW].astype(np.float32)
    px, py, pz = xx + f * FLOW[0], yy + f * FLOW[1], (zz - GZ / 2) * DZ
    look = lambda k, s, dx, dy, dz: nd.map_coordinates(
        _n[k], [pz * s + dz, py * s + dy, px * s + dx], order=1, mode="grid-wrap")
    bend = (look("c", 0.12, 5, 9, f * 0.25) - 0.55) * 90               # zawirowania: szum wygina szum
    px, py = px + bend, py + (look("c", 0.12, 53, 41, 30 + f * 0.25) - 0.55) * 90
    big = look("a", 0.26, 0, 0, f * 0.35)
    fine = look("b", 0.75, 0, 0, 11 + f * 0.6)
    thin = np.clip((f - HOLD) / (N - 3 - HOLD), 0, 1) ** 1.1          # rzednie: próg rośnie, zostają strzępy
    k = 0.34 - 0.24 * thin                                            # rzadki gaz ma duże, miękkie strzępy
    n = (big * (1 - k) + fine * k - 0.55) / 0.13                      # ok. −2…2
    # odsłania się od postaci (z prawej), najdłużej zostaje w lewym dole, gdzie gaz jest na ilustracji
    keep = np.exp(-((xx - 60) / 140) ** 2 - ((yy - 165) / 70) ** 2)
    first = np.exp(-((xx - FIG[0]) / 150) ** 2 - ((yy - FIG[1]) / 150) ** 2)
    level = 0.5 * thin - 0.35 + n * (1.25 - 0.7 * thin) - thin * (3.5 - 1.6 * keep + 0.9 * first)
    rho = ss(-0.5 - 1.0 * thin, 1.7 + 0.7 * thin, level) * (0.034 - 0.018 * thin) * DZ
    rho *= 1 - ss(N - 10, N - 1, f)
    # światło: z góry z lewej (przesunięcie warstw po ukosie) i od przodu
    sh = np.zeros_like(rho)
    acc = rho[:, :14].sum(1)                                          # nad kadrem też jest gaz
    for j in range(GH):
        acc = nd.shift(acc, (0, 0.55), order=1, mode="nearest") * 0.955 + rho[:, j]
        sh[:, j] = acc
    front = np.cumsum(rho, 0) - rho                                   # z = 0 najbliżej widza
    lit = np.exp(-sh * 0.30) * 0.95 + np.exp(-front * 0.9) * 0.22
    a = 1 - np.exp(-rho)
    tr = np.exp(-front)
    cover = (a * tr).sum(0)
    lum = (a * tr * lit).sum(0) / np.maximum(cover, 1e-3)
    # kłęby jako miękkie bryły: światło z lewej-góry na powierzchni gazu (głębokość, do której sięga wzrok)
    deep_z = cv2.GaussianBlur(tr.sum(0), (0, 0), 7.0)
    gy, gx = np.gradient(cv2.GaussianBlur(tr.sum(0), (0, 0), 18.0) * 0.7 + deep_z * 0.3)
    relief = np.tanh((gx * 0.5 + gy * 0.85) * RELIEF)
    lum = np.clip(lum + 0.2 * (1 - 0.6 * thin) * relief, 0, 1)
    col = np.stack([np.interp(DARK + lum * LIGHT, RAMP[:, 0], RAMP[:, c]) for c in (1, 2, 3)], -1)
    # do HOLD kadr jest szczelny: prześwity w objętości zamyka ciemny gaz z głębi
    back = (1 - cover) * (1 - ss(HOLD, HOLD + 9, f))
    deep = np.array([np.interp(DARK, RAMP[:, 0], RAMP[:, c]) for c in (1, 2, 3)])
    rgb = col * cover[..., None] + deep * back[..., None]
    return rgb.astype(np.float32), (cover + back).astype(np.float32)


def frame(job):
    f, out, bg = job
    rgb, cover = gas(f)
    up = lambda a: cv2.resize(a.astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)
    rgb, cover = up(rgb), np.clip(up(cover), 0, 1)
    if f <= HOLD:
        cover[:] = 1
    if f == N - 1:
        rgb[:] = cover[:] = 0
    shade = 1 - 0.35 * cv2.GaussianBlur(cover, (0, 0), 14)            # chmura rzuca cień
    tr = (1 - cover) * shade
    mask = np.dstack([0 * tr, tr, 0 * tr]) * 255 + 0.5                # stara ilustracja znika od razu
    rgb = np.clip(rgb + 0.5, 0, 255).astype(np.uint8)
    mask = np.clip(mask, 0, 255).astype(np.uint8)
    np.savez_compressed(out / f"f_{f:02d}.npz", rgb=rgb, mask=mask)
    if bg:
        import malowanie
        g, m = malowanie.paint(rgb, mask)
        o, nw = (np.asarray(Image.open(p).convert("RGB").resize((W, H)), np.float32) for p in bg)
        pv = g + o * (m[..., :1] / 255) + nw * (m[..., 1:2] / 255)
        Image.fromarray(np.clip(pv, 0, 255).astype(np.uint8)).save(out / f"pv_{f:02d}.png")
    return f


def pack(src):
    from malowanie import paint
    from pack import save
    a, b = (np.zeros((COLS * H, COLS * W, 3), np.uint8) for _ in range(2))
    for i in range(N):
        d = np.load(src / f"f_{i:02d}.npz")
        rgb, mask = d["rgb"], d["mask"]
        if i < N - 1:                                                 # ostatnia klatka musi być czystą ilustracją
            rgb, mask = paint(rgb, mask)
        y, x = i // COLS * H, i % COLS * W
        a[y:y + H, x:x + W] = np.sqrt(rgb / 255.0) * 255 + 0.5
        b[y:y + H, x:x + W] = mask
    save(Image.fromarray(a), "char_enter_3d_butcher.webp", quality=92, method=6)
    save(Image.fromarray(b), "char_enter_3d_butcher_mask.webp", lossless=True, quality=60, method=4, exact=True)
    h = np.zeros((N * 2, 1, 12), "<f4")
    h[..., :9] = np.eye(3).ravel()
    save(Image.fromarray(np.frombuffer(h.tobytes(), np.uint8).reshape(N * 2, -1, 4), "RGBA"), "char_enter_3d_butcher_path.png")


def main():
    out = Path(sys.argv[1])
    opt = dict(a[2:].split("=", 1) for a in sys.argv[2:] if "=" in a)
    if "--pack" in sys.argv:
        return pack(out)
    out.mkdir(parents=True, exist_ok=True)
    fs = [int(v) for v in opt["frames"].split(",")] if "frames" in opt else range(N)
    bg = opt["bg"].split(",") if "bg" in opt else None
    with ProcessPoolExecutor(3) as ex:
        for f in ex.map(frame, [(f, out, bg) for f in fs]):
            print(f, end=" ", flush=True)
    print()


if __name__ == "__main__":
    main()
