#!/usr/bin/env python3
"""Zmiana bohatera, klasa `butcher` (26.12.2026): postać rozpyla gaz – klatki bez three.js, objętość liczona w numpy.

    python3 butcher_gaz.py DIR [--frames=0,8,20] [--bg=stara.png,nowa.png]   → DIR/f_00.npz … (i podgląd DIR/pv_00.png)
    python3 butcher_gaz.py DIR --pack                                       → taśmy w assets/anim/char_enter_3d/

Kłęby lecą z lufy w lewo, odbijają się i zalewają kadr, potem rzedną. Gęstość = kłęby × szum 3D, światło z góry z lewej
i od wylotu lufy. Barwy zmierzone na gazie z ilustracji autora. Układ danych jak w pack.py (taśma, maska R/G, _path);
ilustracja się nie rozpada, więc bez `_id`. Wersja B – pędzle z malowanie.py. MUZZLE pasuje do kadru
char_screen_butcher.png; po zmianie kadru policz klatki od nowa."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as nd

N, COLS, W, H = 49, 7, 960, 540
GW, GH, GZ, DZ = 480, 270, 36, 6.0        # siatka objętości; DZ – grubość plastra w pikselach siatki
MUZZLE = np.array([190.0, 160.0, 0.0])    # wylot lufy w siatce GW × GH
FIG = np.array([335.0, 150.0])            # środek postaci – stąd odsłania się nowa ilustracja
HIT = 18                                  # hit_frame we wpisie manifestu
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


def puffs():
    """Kłęby: chwila wylotu, punkty krzywej (lufa → w lewo → cel), promień końcowy, czas życia, siła."""
    r, out = np.random.default_rng(7), []
    for i in range(150):                   # chmura zalewająca kadr; cele równo po kadrze (ciąg Haltona)
        u, v = ((i + 0.5) * 0.7548776662) % 1, ((i + 0.5) * 0.5698402910) % 1
        dst = np.array([-20 + u * 520, -15 + v * 300, r.uniform(-60, 70)])
        far = max(0.0, (dst[0] - 120) / 360)
        turn = np.array([r.uniform(-30, 90), 165 + r.uniform(-55, 75), r.uniform(-30, 60)])
        out.append((1 + 8 * (0.5 * r.random() + 0.5 * far), turn, dst, r.uniform(44, 66), r.uniform(12, 16), 1.0, 0))
    for i in range(130):                   # strumień z lufy – leci do końca, coraz słabszy
        t0 = 0.5 + 32 * (i / 130) ** 1.15
        dst = np.array([r.uniform(-60, 60), 172 + r.normal(0, 38), r.uniform(-40, 40)])
        turn = MUZZLE * 0.45 + dst * 0.55
        turn[1] = 164 + (dst[1] - 164) * 0.3
        out.append((t0, turn, dst, r.uniform(20, 34), r.uniform(9, 12), 1.25, 1))
    return out


def field(f):
    """Gęstość kłębów w chwili f na siatce co 4 piksele (Z, Y, X)."""
    z = (np.arange(GZ) - GZ / 2) * DZ
    y, x = np.arange(0, GH + 4, 4.0), np.arange(0, GW + 4, 4.0)
    d = np.zeros((GZ, len(y), len(x)), np.float32)
    for t0, turn, dst, rad, dur, power, jet in puffs():
        a = (f - t0) / dur
        if a <= 0:
            continue
        s = 1 - (1 - min(a, 1)) ** 2.2
        p = (1 - s) ** 2 * MUZZLE + 2 * s * (1 - s) * turn + s * s * dst
        late = max(0.0, a - 1)
        p = p + np.array([-2.0, -5.0, 0]) * late                      # po dolocie dryf w górę
        rr = 7 + (rad - 7) * min(a, 1) ** (0.8 if jet else 1.0) + late * 9
        fade = power * (1 - ss(0.75, 1.9, a) if jet else 1)
        if fade <= 0.01:
            continue
        gx = np.exp(-((x - p[0]) / rr) ** 2)
        gy = np.exp(-((y - p[1]) / rr) ** 2)
        gz = np.exp(-((z - p[2]) / rr) ** 2)
        d += (fade * gz[:, None, None] * gy[None, :, None] * gx[None, None, :]).astype(np.float32)
    return d


_n = {}


def gas(f):
    """Barwa gazu (premultiplied, 0–255) i krycie w GW × GH."""
    if not _n:
        _n.update(a=noise3(1), b=noise3(2))
    d = field(f)
    zz, yy, xx = np.mgrid[0:GZ, 0:GH, 0:GW].astype(np.float32)
    dens = nd.map_coordinates(d, [zz, yy / 4, xx / 4], order=1)
    # szum rozchodzi się od lufy razem z gazem
    e = 0.5 + 1.2 * (1 - np.exp(-f / 11))
    px, py, pz = (xx - MUZZLE[0]) / e, (yy - MUZZLE[1]) / e, (zz - GZ / 2) * DZ / e
    big = nd.map_coordinates(_n["a"], [pz * 0.42 + f * 0.35, py * 0.42 + f * 0.5, px * 0.42 + f * 0.7], order=1, mode="grid-wrap")
    fine = nd.map_coordinates(_n["b"], [pz * 1.15 + 11, py * 1.15 + f * 0.8, px * 1.15 + f * 1.1], order=1, mode="grid-wrap")
    thin = ss(HIT - 5, N - 1, f)                                      # rzednie: próg rośnie, zostają strzępy
    k = 0.4 - 0.22 * thin                                             # rzadki gaz ma duże, miękkie strzępy
    n = (big * (1 - k) + fine * k - 0.55) / 0.13                      # ok. −2…2
    dm = np.sqrt((xx - MUZZLE[0]) ** 2 + (yy - MUZZLE[1]) ** 2 + ((zz - GZ / 2) * DZ) ** 2)
    n = n * (1 - np.exp(-dm / 28))                                    # przy lufie gaz zbity, bez dziur
    # rzednie najpierw na postaci, najdłużej w lewym dole, gdzie gaz jest na ilustracji
    keep = np.exp(-((xx - 70) / 130) ** 2 - ((yy - 170) / 75) ** 2)
    body = np.minimum(np.log(np.maximum(dens, 1e-4) / 0.5) * 0.8, 0.12)   # nasycenie: szum rzeźbi kłęby także w środku chmury
    level = body + n * (1.15 - 0.35 * thin) - thin * (3.6 - 1.8 * keep)
    rho = ss(-0.25 - 1.1 * thin, 1.7 + 0.6 * thin, level) * (0.034 - 0.018 * thin) * DZ
    rho *= 1 - ss(N - 9, N - 1, f)
    # światło: z góry z lewej (przesunięcie warstw po ukosie) i od przodu
    sh = np.zeros_like(rho)
    acc = rho[:, :14].sum(1)                                          # nad kadrem też jest gaz
    for j in range(GH):
        acc = nd.shift(acc, (0, 0.55), order=1, mode="nearest") * 0.985 + rho[:, j]
        sh[:, j] = acc
    front = np.cumsum(rho, 0) - rho                                   # z = 0 najbliżej widza
    lit = np.exp(-sh * 0.30) * 0.95 + np.exp(-front * 0.9) * 0.14
    burst = np.exp(-((f - 5) / 9) ** 2) * 0.8 + 0.35 * (1 - ss(26, 44, f))
    lit = lit + burst * np.exp(-dm / 48)
    a = 1 - np.exp(-rho)
    tr = np.exp(-front)
    cover = (a * tr).sum(0)
    lum = (a * tr * lit).sum(0) / np.maximum(cover, 1e-3)
    l = 34 + lum * 118
    col = np.stack([np.interp(l, RAMP[:, 0], RAMP[:, k]) for k in (1, 2, 3)], -1)
    return (col * cover[..., None]).astype(np.float32), cover.astype(np.float32)


def reveal(f):
    """Ile nowej ilustracji widać (0…1) w GW × GH: dymny front od postaci na cały kadr, pod gazem."""
    y, x = np.mgrid[0:GH, 0:GW].astype(np.float32)
    n = _n["a"][20][(y * 0.35).astype(int) % 96, (x * 0.35).astype(int) % 96]
    n = cv2.GaussianBlur(n, (0, 0), 3)
    r = np.hypot((x - FIG[0]) / 1.35, y - FIG[1]) + (n - 0.55) * 170
    front = 45 + 375 * (f / 17) ** 0.85
    return 1 - ss(front - 55, front + 12, r)


def frame(job):
    f, out, bg = job
    rgb, cover = gas(f)
    w = reveal(f) if f < 21 else np.ones((GH, GW), np.float32)
    up = lambda a: cv2.resize(a.astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)
    rgb, cover, w = up(rgb), np.clip(up(cover), 0, 1), np.clip(up(w), 0, 1)
    if f == 0:
        w[:] = rgb[:] = cover[:] = 0
    if f == N - 1:
        rgb[:] = cover[:] = 0
    shade = 1 - 0.35 * cv2.GaussianBlur(cover, (0, 0), 14)            # chmura rzuca cień
    tr = (1 - cover) * shade
    mask = np.dstack([tr * (1 - w), tr * w, 0 * w]) * 255 + 0.5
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


def sheet(src, soft):
    from malowanie import paint
    a, b = (np.zeros((COLS * H, COLS * W, 3), np.uint8) for _ in range(2))
    for i in range(N):
        d = np.load(src / f"f_{i:02d}.npz")
        rgb, mask = d["rgb"], d["mask"]
        if soft and 0 < i < N - 1:                                    # skrajne klatki muszą być czyste ilustracje
            rgb, mask = paint(rgb, mask)
        y, x = i // COLS * H, i % COLS * W
        a[y:y + H, x:x + W] = np.sqrt(rgb / 255.0) * 255 + 0.5
        b[y:y + H, x:x + W] = mask
    return a, b


def pack(src):
    from pack import save
    for soft in (False, True):
        a, b = sheet(src, soft)
        name = "char_enter_3d_butcher" + ("_b" if soft else "")
        save(Image.fromarray(a), name + ".webp", quality=92, method=6)
        save(Image.fromarray(b), name + "_mask.webp", lossless=True, quality=60, method=4, exact=True)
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
