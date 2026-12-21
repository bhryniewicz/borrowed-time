#!/usr/bin/env python3
"""Grafiki do MAKIET ekranu trwałych ulepszeń (Drzewo Blizn), koncepcje A / B / C (Grafik, 21.12.2026).

ROBOCZE – szkice kompozycji (ComfyUI niedostępne w tej sesji); docelowe ilustracje robi autor / ComfyUI. Konwencja
ilustracji postaci (assets/sprites/characters/screen/): ciemny fiolet, mgła, miękkie malarskie plamy.

  A  body-bg.png       – plecy pracownika z rozłożonymi ramionami (pole wysokości z brył + światło + filtr Kuwahary)
     scar-<n>.png      – 4 blizny (cięcie szyte, cięcie z klamrami, pazury, wypalony krzyż) 256×96, światło z góry
     brand.png         – wypalone piętno Paktu 192×192
     brush.png         – maska pociągnięcia pędzla 256×96 (R = czas dotarcia farby, A = włosie)
  B  desk-bg.png       – biurko w ciemności, dwie poświaty świec
     file-sheet.png    – teczka z arkuszem akt 1480×920 (papier, plamy, spinacz, zakładki po prawej – rysuje je gra)
     file-photo.png    – zdjęcie służbowe (kadr z char_screen_condemned)
  B, C  stamp-round.png, stamp-box.png – odciski pieczątki firmy (P1, P2 z art/v3/makiety/pieczatka_undevil.py)
  C  stone-niche.png   – kamień z niszą na ulepszenie 200×232 (tło koncepcji C = mini arty Kręgów z gen_circle_arts.py)
     shelf-shade.png   – mrok pod półką

Uruchom: python3 art/v3/gen_scar_tree_mock.py [A|B|C …]
Wynik: assets/sprites/v3/scar_tree/
"""
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "assets", "sprites", "v3", "scar_tree")
PARTS = sys.argv[1:] or ["A", "B", "C"]


# --- narzędzia -------------------------------------------------------------------------------------------------------

def noise(h, w, cell, seed, octaves=4):
    """Szum wartości fbm 0..1."""
    out = np.zeros((h, w), np.float32)
    a, tot = 1.0, 0.0
    for k in range(octaves):
        c = max(1.0, cell / 2 ** k)
        r = np.random.default_rng(seed + k * 17)
        g = r.random((int(h / c) + 3, int(w / c) + 3)).astype(np.float32)
        big = cv2.resize(g, None, fx=c, fy=c, interpolation=cv2.INTER_CUBIC)
        out += big[:h, :w] * a
        tot += a
        a *= 0.55
    return np.clip(out / tot, 0, 1)


def grad(z):
    z = z.astype(np.float32)
    return cv2.Sobel(z, cv2.CV_32F, 1, 0, ksize=3) / 8, cv2.Sobel(z, cv2.CV_32F, 0, 1, ksize=3) / 8


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def kuwahara(img, r):
    """Malarskie plamy: w każdym pikselu średnia z najspokojniejszej z 4 ćwiartek okna."""
    img = np.ascontiguousarray(img, np.float32)
    k = r + 1
    lum = img.mean(-1)
    mean = cv2.blur(img, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT)
    m1 = cv2.blur(lum, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT)
    var = cv2.blur(lum * lum, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT) - m1 * m1
    best, out = None, None
    for dy in (0, -r):
        for dx in (0, -r):
            m = np.float32([[1, 0, -dx], [0, 1, -dy]])
            sz = (img.shape[1], img.shape[0])
            v = cv2.warpAffine(var, m, sz, borderMode=cv2.BORDER_REFLECT)
            c = cv2.warpAffine(mean, m, sz, borderMode=cv2.BORDER_REFLECT)
            if best is None:
                best, out = v, c.copy()
            else:
                sel = v < best
                out[sel] = c[sel]
                best = np.minimum(best, v)
    return out


def save(name, arr):
    os.makedirs(OUT, exist_ok=True)
    im = Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8))
    im.save(os.path.join(OUT, name), optimize=True)
    print(name, im.size, im.mode)


def mix(a, b, t):
    if np.ndim(t) == 2:
        t = t[..., None]
    return np.asarray(a, np.float32) * (1 - t) + np.asarray(b, np.float32) * t


def mist(h, w, seed, stretch=2.0):
    n = noise(h, int(w / stretch) + 2, 90, seed, 5)
    return cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC)


def bristles(h, w, seed):
    """Ślady włosia: szum mocno rozciągnięty w poziomie."""
    r = np.random.default_rng(seed)
    g = r.random((h, max(2, w // 40))).astype(np.float32)
    return cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)


# --- A: plecy ---------------------------------------------------------------------------------------------------------

def body():
    W, H = 960, 540
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    cx = 480.0
    ax = np.abs(xx - cx)  # symetria: prawa połowa
    lx = np.where(xx < cx, -1.0, 1.0)

    def cap(p0, p1, r0, r1, flat=1.0):
        """Kapsuła (kończyna): wysokość ponad płaszczyzną, −1 poza."""
        d = np.array(p1, np.float32) - np.array(p0, np.float32)
        t = np.clip(((ax - p0[0]) * d[0] + (yy - p0[1]) * d[1]) / float(d @ d), 0, 1)
        r = r0 + (r1 - r0) * t
        q = np.hypot(ax - p0[0] - d[0] * t, yy - p0[1] - d[1] * t) / r
        return np.where(q < 1, np.sqrt(np.clip(1 - q * q, 0, 1)) * r * flat, -((q - 1) * r))

    def ell(x, y, rx, ry, h, a=0.0):
        c, s = math.cos(a), math.sin(a)
        u, v = ((ax - x) * c + (yy - y) * s) / rx, (-(ax - x) * s + (yy - y) * c) / ry
        return np.exp(-(u * u + v * v) * 1.6) * h

    # tułów: obrys V, talia, biodra
    ty = np.array([96, 118, 140, 165, 200, 260, 330, 400, 450, 540], np.float32)
    tw = np.array([30, 52, 98, 146, 172, 160, 140, 120, 118, 132], np.float32)
    half = np.interp(yy[:, 0], ty, tw)
    half = cv2.GaussianBlur(half.reshape(-1, 1), (1, 41), 9).reshape(-1, 1)
    q = ax / half
    torso = np.where((q < 1) & (yy > 92), np.sqrt(np.clip(1 - q ** 2.6, 0, 1)) * 74, -(q - 1) * half)
    torso = np.where(yy < 92, -(92 - yy) - 12, torso)
    parts = [torso,
             cap((128, 170), (262, 178), 41, 31, 0.95),   # ramię
             cap((262, 178), (392, 128), 30, 19, 0.95),   # przedramię
             cap((392, 128), (440, 104), 21, 17, 0.8),    # dłoń
             cap((0, 84), (0, 126), 33, 48, 1.1),        # kark
             ]
    k = 13.0
    st = np.stack(parts) / k
    mx = st.max(0)
    z = (mx + np.log(np.exp(st - mx).sum(0))) * k
    # głowa (łysa, pochylona) – osobno, z twardszym brzegiem
    hq = np.hypot(ax / 40, (yy - 58) / 48)
    head = np.where(hq < 1, 60 + np.sqrt(np.clip(1 - hq * hq, 0, 1)) * 46, -99)
    ear = np.hypot((ax - 41) / 6, (yy - 64) / 11)
    head = np.where((ear < 1) & (head < 0), 62 + (1 - ear) * 14, head)
    hq = np.minimum(hq, ear)
    mask = smooth(-1.5, 2.5, np.maximum(z, np.where(hq < 1, 9, -9)))
    zz = z.copy()
    # mięśnie i kości (tylko plecy)
    zz += ell(76, 214, 44, 60, 17, 0.35)      # łopatka
    zz -= ell(46, 236, 11, 62, 9, 0.3)        # rowek przy łopatce
    zz -= ell(104, 268, 40, 13, 8, -0.5)      # dolny brzeg łopatki
    zz += ell(56, 138, 60, 22, 14, 0.35)      # czworoboczny
    zz += ell(150, 164, 32, 36, 9)            # naramienny
    zz -= ell(190, 178, 16, 30, 4, 0.2)
    zz += ell(226, 164, 40, 15, 7, 0.05)      # triceps
    zz += ell(118, 300, 30, 80, 9, 0.15)      # najszerszy
    zz += ell(24, 330, 17, 150, 13)           # prostowniki
    zz -= ell(0, 320, 9, 210, 12)             # rowek kręgosłupa
    for i in range(9):
        zz += ell(0, 178 + i * 31, 7, 8, 5.5)  # kręgi
    for i in range(6):
        zz -= ell(92, 290 + i * 21, 46, 6, 2.3, 0.32)  # żebra
    zz -= ell(30, 470, 12, 14, 6)
    zz += (noise(H, W, 26, 5) - 0.5) * 5
    fold = ell(0, 104, 30, 4, 7) + ell(0, 92, 26, 4, 5)  # fałdy karku
    zz = np.where(head > zz, head, zz - fold)
    zz = cv2.GaussianBlur(zz.astype(np.float32), (0, 0), 1.9)
    gx, gy = grad(zz)
    nl = np.sqrt(gx * gx + gy * gy + 1)
    nx, ny, nz = -gx / nl, -gy / nl, 1 / nl
    key = np.clip(nx * -0.42 + ny * -0.66 + nz * 0.62, 0, 1)
    rim = smooth(0.5, 0.95, 1 - nz) * np.clip(0.45 - ny * 0.9, 0, 1)
    # tło: mgła i poświata za postacią
    m1, m2 = mist(H, W, 31), mist(H, W, 77, 3.0)
    glow = np.exp(-(((xx - cx) / 330) ** 2 + ((yy - 170) / 210) ** 2))
    bg = mix((0.050, 0.043, 0.068), (0.20, 0.155, 0.27), glow * 0.9 + 0.18 * m1)
    bg = bg * (0.55 + 0.95 * m1)[..., None]
    # żelazne belki z łańcuchami w tle
    for bx in (92, 868):
        bar = smooth(20, 13, np.abs(xx - bx)) * 0.55
        bg = mix(bg, (0.04, 0.036, 0.05), bar * (0.5 + 0.5 * m2))
    # czerwone ogniki po bokach
    for (fx, fy, s) in ((120, 402, 1.0), (842, 420, 0.9), (208, 446, 0.55), (756, 456, 0.5)):
        d = np.hypot(xx - fx, (yy - fy) * 0.8)
        fl = np.exp(-(d / (30 * s)) ** 2) * 0.55 + np.exp(-(((xx - fx) / (4.5 * s)) ** 2 + ((yy - fy + 5) / (11 * s)) ** 2))
        bg += fl[..., None] * np.float32((0.62, 0.07, 0.07)) * 0.75
    skin = mix((0.115, 0.095, 0.135), (0.50, 0.41, 0.47), np.clip(key * 1.15 - 0.12, 0, 1) ** 1.35)
    skin = skin * (0.86 + 0.28 * noise(H, W, 40, 9))[..., None]
    skin += rim[..., None] * np.float32((0.36, 0.29, 0.47)) * 0.85
    fade = 1 - 0.55 * smooth(250, 430, ax)  # dłonie toną we mgle
    skin = mix(bg, skin, fade)
    img = mix(bg, skin, mask)
    # kajdany na nadgarstkach
    w = cap((372, 135), (386, 130), 27, 27)
    band = smooth(-1, 1.5, w) * smooth(11, 9, np.abs((ax - 379) * 0.94 - (yy - 132) * 0.34))
    sh = np.clip(0.5 - ny * 0.8, 0, 1)
    img = mix(img, mix((0.05, 0.045, 0.06), (0.32, 0.29, 0.38), sh), band * 0.95)
    img[:] = mix(img, (0.045, 0.04, 0.055), 0.0)
    for i in range(16):  # ogniwa łańcucha w górę
        px, py = 384 + i * 5.2, 112 - i * 9.5
        rr = np.hypot((ax - px) / (5.5 if i % 2 else 3), (yy - py) / 7)
        img = mix(img, (0.115, 0.10, 0.14), smooth(1.15, 0.95, rr) * smooth(0.45, 0.65, rr) * 0.9)
    # mgła z przodu u dołu, winieta
    fog = smooth(400, 545, yy) * (0.35 + 0.75 * m2)
    img = mix(img, (0.125, 0.10, 0.165), np.clip(fog, 0, 0.92))
    img = kuwahara(img.astype(np.float32), 4)
    img = img * (0.94 + 0.12 * bristles(H, W, 3)[..., None])
    vig = 1 - 0.55 * smooth(0.55, 1.15, np.hypot((xx - cx) / 560, (yy - 250) / 340))
    save("body-bg.png", img * vig[..., None])


def _lit(hm, light=0.9):
    gx, gy = grad(hm)
    return np.clip(-gy * light - gx * 0.35 * light, -1, 1)


def scars():
    W, H = 256, 96
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    mid = H / 2

    def cut(x0, x1, y0, amp, wd, seed, slope=0.0):
        """Rozcięcie: (głębokość rany 0..1, opuchlizna 0..1, linia środka)."""
        t = np.clip((xx - x0) / (x1 - x0), 0, 1)
        r = np.random.default_rng(seed)
        ph = r.random(2) * 6
        line = y0 + slope * (xx - W / 2) + np.sin(t * 5 + ph[0]) * amp + np.sin(t * 13 + ph[1]) * amp * 0.35
        prof = np.clip(np.sin(t * math.pi), 0, 1) ** 0.55
        jag = (noise(H, W, 9, seed + 4, 2) - 0.5) * 3
        d = np.abs(yy - line + jag)
        inside = (xx > x0) & (xx < x1)
        core = smooth(wd * 1.15, wd * 0.45, d / np.maximum(prof, 0.05)) * inside
        swell = np.exp(-(d / (wd * 2.6 * np.maximum(prof, 0.1))) ** 2) * inside
        return core, swell, line

    def thread(line, x, half, tilt):
        ly = line[int(mid), int(x)]
        d = np.abs((xx - x) - (yy - ly) * tilt)
        return smooth(2.6, 1.4, d) * (np.abs(yy - ly) < half), ly

    def compose(name, cuts, stitches=0, staples=0):
        core, swell = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
        for c, s, _ in cuts:
            core, swell = np.maximum(core, c), np.maximum(swell, s)
        hm = swell * 13 - core * 16
        lit = _lit(hm)
        n = noise(H, W, 12, len(name), 3)
        flesh = mix((0.42, 0.17, 0.19), (0.72, 0.42, 0.42), np.clip(0.45 + lit * 0.9 + (n - 0.5) * 0.5, 0, 1))
        blood = mix((0.16, 0.02, 0.03), (0.62, 0.06, 0.06), np.clip(0.4 - lit * 0.9 + (n - 0.5) * 0.9, 0, 1))
        rgb = mix(flesh, blood, core)
        a = np.clip(smooth(0.16, 0.62, swell) * 0.95 + core, 0, 1)
        line = cuts[0][2]
        r = np.random.default_rng(len(name) + 5)
        for i in range(stitches):
            x = 36 + i * (W - 72) / max(1, stitches - 1) + r.uniform(-3, 3)
            m, ly = thread(line, x, 21, r.uniform(-0.35, 0.35))
            sh, _ = thread(line, x + 1.5, 22, 0.0)
            rgb = mix(rgb, (0.05, 0.04, 0.05), m)
            a = np.maximum(a, m)
            for s in (-1, 1):  # dziurki po igle
                h = np.exp(-(((xx - x) / 5) ** 2 + ((yy - ly - s * 21) / 4) ** 2) * 1.4)
                rgb = mix(rgb, (0.32, 0.03, 0.04), np.clip(h, 0, 1) * (1 - m))
                a = np.maximum(a, np.clip(h * 1.2, 0, 1))
        for i in range(staples):
            x = 40 + i * (W - 80) / max(1, staples - 1)
            ly = line[int(mid), int(x)]
            box = (np.abs(xx - x) < 4) & (np.abs(yy - ly) < 19)
            leg = (np.abs(xx - x) < 7) & (np.abs(np.abs(yy - ly) - 18) < 3)
            m = cv2.GaussianBlur((box | leg).astype(np.float32), (0, 0), 0.8)
            v = np.clip(0.55 - (xx - x) * 0.11, 0, 1)
            rgb = mix(rgb, mix((0.13, 0.12, 0.16), (0.66, 0.62, 0.68), v), m)
            a = np.maximum(a, m)
        out = np.dstack([kuwahara(rgb.astype(np.float32), 2), a])
        save(name, out)

    compose("scar-1.png", [cut(14, 242, mid, 5, 7, 2)], stitches=7)
    compose("scar-2.png", [cut(20, 236, mid, 4, 6, 8)], staples=5)
    compose("scar-3.png", [cut(26, 214, mid, 4, 5, 12, -0.06), cut(40, 244, mid - 27, 4, 4.5, 14, -0.06),
                           cut(16, 200, mid + 27, 4, 4.5, 16, -0.06)])
    compose("scar-4.png", [cut(10, 246, mid, 7, 9, 21, 0.05)], stitches=5)
    # wzór przed kupnem: przerywana kreska kredy
    seg = ((xx % 26) < 15) & (xx > 18) & (xx < 238)
    ln = mid + np.sin(xx / 34) * 4
    chalk = smooth(3.6, 1.8, np.abs(yy - ln)) * seg * smooth(0.2, 0.5, noise(H, W, 3, 6, 2))
    save("chalk.png", np.dstack([np.ones((H, W, 3), np.float32), chalk]))
    # pociągnięcie pędzla: R = czas, A = włosie
    br = bristles(H, W, 44)
    t = np.clip(xx / W * 0.86 + (br - 0.5) * 0.2, 0, 1)
    edge = smooth(46, 34, np.abs(yy - mid) + (noise(H, W, 18, 8) - 0.5) * 16)
    start = smooth(0.0, 0.05, xx / W - br * 0.09 - 0.012 * np.abs(yy - mid) / 10)  # nierówny początek
    dry = smooth(1.02, 0.7, xx / W + (br - 0.5) * 0.7)
    save("brush.png", np.dstack([t, t, t, edge * dry * start]))
    # piętno Paktu: wypalony krąg z odwróconym krzyżem
    S = 192
    yy2, xx2 = np.mgrid[0:S, 0:S].astype(np.float32)
    c = S / 2
    rr = np.hypot(xx2 - c, yy2 - c)
    ring = smooth(8, 5, np.abs(rr - 72))
    cr = np.maximum(smooth(8, 5, np.abs(xx2 - c)) * (np.abs(yy2 - c) < 56),
                    smooth(8, 5, np.abs(yy2 - c - 22)) * (np.abs(xx2 - c) < 34))
    m = np.maximum(ring, cr) * smooth(0.18, 0.4, noise(S, S, 9, 3, 3))
    sw = np.clip(cv2.GaussianBlur(m, (0, 0), 6) * 1.9, 0, 1)
    lit = _lit(sw * 12 - m * 12)
    rgb = mix(mix((0.36, 0.13, 0.15), (0.72, 0.4, 0.4), np.clip(0.4 + lit, 0, 1)),
              mix((0.09, 0.03, 0.04), (0.45, 0.05, 0.05), np.clip(0.4 - lit, 0, 1)), m)
    save("brand.png", np.dstack([rgb, np.clip(sw * 0.95 + m, 0, 1)]))


# --- B: akta ----------------------------------------------------------------------------------------------------------

def desk():
    W, H = 960, 540
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    grain = cv2.resize(noise(H, 30, 12, 4), (W, H), interpolation=cv2.INTER_CUBIC)
    plank = (yy % 108) / 108
    base = mix((0.055, 0.045, 0.07), (0.15, 0.115, 0.175), grain * 0.8 + 0.2 * noise(H, W, 60, 8))
    base *= (1 - 0.7 * smooth(0.035, 0.0, np.minimum(plank, 1 - plank)))[..., None]
    for fx, fy, s in ((36, 470, 1.0), (936, 60, 0.9)):
        d = np.hypot(xx - fx, yy - fy)
        base += (np.exp(-(d / (190 * s)) ** 2) * 0.55)[..., None] * np.float32((0.42, 0.06, 0.09))
    m = mist(H, W, 12)
    base = mix(base, (0.16, 0.125, 0.21), smooth(0.45, 0.9, m) * 0.5)
    vig = 1 - 0.5 * smooth(0.6, 1.2, np.hypot((xx - 480) / 560, (yy - 270) / 330))
    save("desk-bg.png", kuwahara(base.astype(np.float32), 3) * vig[..., None])


def sheet():
    W, H = 1480, 920
    P = 24  # margines na cień
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rgba = np.zeros((H, W, 4), np.float32)

    def rect_mask(x0, y0, x1, y1, seed, rough):
        n = (noise(H, W, 26, seed, 4) - 0.5) * rough
        d = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy)) + n
        return smooth(-0.8, 0.8, d), d

    def over(rgb, a):
        a = a[..., None]
        rgba[..., :3] = rgba[..., :3] * (1 - a) + rgb * a
        rgba[..., 3:] = rgba[..., 3:] * (1 - a) + a

    f, fd = rect_mask(P, P, W - P, H - P, 3, 5)
    sh = cv2.GaussianBlur(np.roll(f, (12, 8), (0, 1)), (0, 0), 9)
    over(np.zeros((H, W, 3), np.float32), sh * 0.7)
    leather = mix((0.15, 0.055, 0.075), (0.30, 0.10, 0.13), noise(H, W, 70, 5, 6))
    leather = leather * (0.75 + 0.35 * smooth(0, 14, fd))[..., None]
    over(leather, f)
    p, pd = rect_mask(P + 20, P + 18, W - P - 22, H - P - 18, 21, 9)
    shp = cv2.GaussianBlur(np.roll(p, (5, 4), (0, 1)), (0, 0), 5)
    over(np.zeros((H, W, 3), np.float32), shp * 0.6 * f)
    bone, shade, fl = np.float32((0.93, 0.835, 0.82)), np.float32((0.83, 0.70, 0.69)), np.float32((0.62, 0.47, 0.47))
    n1, n2 = noise(H, W, 220, 40, 6), noise(H, W, 5, 42, 2)
    pap = mix(bone, shade, np.clip(n1 * 1.5 - 0.35, 0, 1))
    pap = mix(pap, fl, smooth(42, 0, pd + (noise(H, W, 40, 46) - 0.5) * 50) * 0.6)
    pap *= (0.965 + 0.06 * n2)[..., None]
    for x in (W * 0.5,):  # zagięcie
        pap *= (1 - 0.10 * np.exp(-((xx - x) / 2.5) ** 2) + 0.05 * np.exp(-((xx - x - 5) / 4) ** 2))[..., None]
    for (sx, sy, r) in ((1210, 760, 58), (300, 830, 40)):  # ślady kubka
        d = np.abs(np.hypot(xx - sx, yy - sy) - r)
        pap = mix(pap, fl, smooth(5, 1, d) * 0.35 * smooth(0.3, 0.6, noise(H, W, 30, int(sx))))
    over(pap, p)
    save("file-sheet.png", rgba)


def photo():
    src = Image.open(os.path.join(REPO, "assets/sprites/characters/screen/char_screen_condemned.png")).convert("RGB")
    im = src.crop((900, 190, 1420, 790)).resize((208, 240), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    a = np.clip(a * 1.9 + 0.02, 0, 1)
    a = mix(a, a.mean(-1, keepdims=True) * np.float32((1.0, 0.86, 0.9)), 0.55)
    W, H = 240, 296
    out = np.zeros((H, W, 4), np.float32)
    out[..., :3] = (0.94, 0.87, 0.86)
    out[..., :3] *= (0.94 + 0.08 * noise(H, W, 40, 2))[..., None]
    out[..., 3] = 1
    out[16:256, 16:224, :3] = a
    save("file-photo.png", out)


def stamps():
    keep = sys.argv
    sys.argv = ["x", "/tmp", "/tmp"]
    sys.path.insert(0, os.path.join(HERE, "makiety"))
    import pieczatka_undevil as P  # noqa: E402
    sys.argv = keep
    for fn, name, size in ((P.P1, "stamp-round.png", 320), (P.P2, "stamp-box.png", 420)):
        im = fn().image().convert("RGBA")
        im = im.crop(im.getbbox())
        im.thumbnail((size, size), Image.LANCZOS)
        im.save(os.path.join(OUT, name), optimize=True)
        print(name, im.size)


# --- C: kamień z niszą -----------------------------------------------------------------------------------------------------------

def niche():
    W, H = 200, 232
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    ch = 14.0
    ex, ey = np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)
    d = np.minimum(np.minimum(ex, ey), (ex + ey - ch) / 1.414)
    n = noise(H, W, 34, 14, 5)
    stone = mix((0.135, 0.125, 0.175), (0.27, 0.25, 0.335), n)
    bev = smooth(9, 0, d)
    top = np.clip((H / 2 - yy) / 40, -1, 1) * (ey < ex + 6) + np.clip((W / 2 - xx) / 40, -1, 1) * (ex <= ey) * 0.6
    stone = stone * (1 + bev * top * 0.55)[..., None]
    # nisza ostrołukowa
    nx, cx = 74.0, W / 2 - 0.5
    ay = 112.0
    R = nx * 1.15
    arch = np.maximum(np.hypot(xx - (cx - nx + R), yy - ay), np.hypot(xx - (cx + nx - R), yy - ay)) - R
    inn = np.where(yy < ay, arch, np.abs(xx - cx) - nx)
    inn = np.maximum(inn, yy - (H - 46))
    hole = smooth(1, -1, inn)
    lip = np.exp(-((inn - 4) / 3) ** 2)
    stone = stone * (1 + lip * np.where(yy > H - 60, 0.7, -0.25))[..., None]
    deep = mix((0.035, 0.03, 0.045), (0.105, 0.085, 0.135), smooth(-10, -60, inn) * (0.4 + 0.6 * smooth(40, 190, yy)))
    img = kuwahara(mix(stone, deep, hole).astype(np.float32), 2)
    save("stone-niche.png", np.dstack([img, smooth(-0.6, 0.6, d)]))


def shade():
    """Mrok pod półką (koncepcja C): przezroczysty u góry, prawie pełny u dołu, brzeg w smugach mgły."""
    W, H = 960, 360
    yy = np.mgrid[0:H, 0:W][0].astype(np.float32)
    m = mist(H, W, 19, 3.0)
    a = 0.80 * smooth(10, 120, yy + (m - 0.5) * 90) + 0.17 * smooth(140, 285, yy)
    save("shelf-shade.png", np.dstack([np.zeros((H, W, 3), np.float32) + np.float32((0.05, 0.045, 0.06)), a]))


if __name__ == "__main__":
    if "A" in PARTS:
        body()
        scars()
    if "B" in PARTS:
        desk()
        sheet()
        photo()
    if "B" in PARTS or "S" in PARTS:
        stamps()
    if "C" in PARTS:
        niche()
        shade()
