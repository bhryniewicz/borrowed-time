#!/usr/bin/env python3
"""Malowanie klatek z render.mjs przed pack.py – żeby przejście wyglądało jak ilustracje gry, nie jak render.

python3 paint.py stamp|lift|descents <katalog klatek> <katalog wyników> [numery klatek]

Trzy obrazy na klatkę: rgb (scena bez ekranu), shade (ile widać ekranu × cień), zone (0 = temat, 1 = otoczenie).
Otoczenie: rozmyte własnym światłem (temat w nie nie wycieka), uogólnione Kuwahara (plamy farby zamiast faktury),
pociągnięcia wzdłuż krawędzi, kolory ściągnięte do rampy gry, ciemniej ku brzegom. Temat: tylko zmiękczone krawędzie
i lekka farba. Brzegi wszystkiego falują jak rysowane ręką; rgb i shade dostają TĘ SAMĄ falę i to samo rozmycie, więc ekran gry
nadal pasuje do kartki co do piksela.
"""
import json
import shutil
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np

# Rampa z teł gry (menu_office, Kręgi): jasność → kolor cienia, półcienia i światła (RGB).
RAMP = np.array([[0, 0, 0], [21, 19, 25], [32, 29, 38], [52, 47, 61], [88, 78, 94], [146, 128, 142], [216, 190, 190],
    [243, 216, 216]], np.float32)
RAMP_L = RAMP.mean(1)
REDS = np.array([[0, 0, 0], [34, 16, 24], [78, 22, 34], [128, 26, 38], [182, 32, 40], [226, 74, 70],
    [243, 216, 216]], np.float32)
REDS_L = REDS.mean(1)
# Siła na rodzaj: przyciemnienie otoczenia, winieta, ściągnięcie koloru, udział najmocniejszego rozmycia.
LOOK = {"stamp": {"dark": 0.98, "vig": 0.45, "tint": 0.4, "blur": 1.0, "fog": 1.0},
    "lift": {"dark": 0.9, "vig": 0.5, "tint": 0.72, "blur": 0.6, "fog": 0.55},
    "descents": {"dark": 1.0, "vig": 0.35, "tint": 0.3, "blur": 0.4, "fog": 0.35}}
FOG = np.array([44, 38, 58], np.float32)    # mgła z ekranu wyboru postaci i menu


def noise(h, w, cell, seed):
    r = np.random.default_rng(seed)
    g = r.standard_normal((max(2, h // cell + 3), max(2, w // cell + 3))).astype(np.float32)
    n = cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)
    return n / (n.std() + 1e-6)


def blur(a, s):
    return cv2.GaussianBlur(a, (0, 0), s, borderType=cv2.BORDER_REPLICATE) if s > 0.05 else a


def kuwahara(im, r, q=6.0):
    """Uogólniony filtr Kuwahary: 8 wycinków, waga = odwrotność wariancji (gładkie plamy, ostre granice plam)."""
    y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    d, ang = np.hypot(x, y), np.arctan2(y, x)
    lum = im.mean(2)
    num, den = np.zeros_like(im), np.zeros(im.shape[:2], np.float32)
    for k in range(8):
        da = np.abs((ang - k * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi)
        w = np.exp(-(d / (r * 0.6)) ** 2) * (d <= r + 0.5) * np.clip(1.25 - da / (np.pi / 4), 0, 1)
        w[r, r] = 1.0
        w /= w.sum()
        m = cv2.filter2D(im, -1, w, borderType=cv2.BORDER_REFLECT)
        l1 = cv2.filter2D(lum, -1, w, borderType=cv2.BORDER_REFLECT)
        v = np.maximum(cv2.filter2D(lum * lum, -1, w, borderType=cv2.BORDER_REFLECT) - l1 * l1, 0)
        a = 1.0 / (1.0 + np.sqrt(v)) ** q
        num += m * a[..., None]
        den += a
    return num / den[..., None]


def flow(lum, s):
    """Kierunek pociągnięcia: wzdłuż krawędzi, a gdzie ich brak – łagodna fala w poprzek kadru."""
    gx, gy = cv2.Sobel(lum, cv2.CV_32F, 1, 0, ksize=3), cv2.Sobel(lum, cv2.CV_32F, 0, 1, ksize=3)
    a, b, c = blur(gx * gx, s), blur(gx * gy, s), blur(gy * gy, s)
    th = 0.5 * np.arctan2(2 * b, a - c) + np.pi / 2
    h, w = lum.shape
    free = 0.35 + 0.5 * noise(h, w, w // 5, 7)
    k = np.clip((a + c) / 60.0, 0, 1)
    cs, sn = np.cos(2 * th) * k + np.cos(2 * free) * (1 - k), np.sin(2 * th) * k + np.sin(2 * free) * (1 - k)
    th = 0.5 * np.arctan2(sn, cs)
    return np.cos(th), np.sin(th)


def smear(im, u, v, n, step=1.0):
    h, w = im.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    out = np.zeros_like(im)
    for i in range(-n, n + 1):
        out += cv2.remap(im, (x + u * i * step).astype(np.float32), (y + v * i * step).astype(np.float32),
            cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    return out / (2 * n + 1)


def grade(im, amount):
    """Szarości i brązy → rampa gry, czerwienie → rampa krwi; jasność zostaje."""
    l = im.mean(2)
    cold = np.stack([np.interp(l, RAMP_L, RAMP[:, c]) for c in range(3)], 2)
    hot = np.stack([np.interp(l, REDS_L, REDS[:, c]) for c in range(3)], 2)
    red = np.clip((im[..., 0] - np.maximum(im[..., 1], im[..., 2])) / (im[..., 0] + 12.0) * 2.2 - 0.55, 0, 1)[..., None]
    red = blur(red[..., 0], 1.2)[..., None]
    to = cold * (1 - red) + hot * red
    return (im * (1 - amount) + to * amount).astype(np.float32)


def paint(job):
    src, dst, kind, i, seed = job
    lk = LOOK[kind]
    rd = lambda n: cv2.imread(str(src / f"{n}_{i:03d}.png")).astype(np.float32)
    rgb, shade, zone = rd("rgb")[..., ::-1].copy(), rd("shade")[..., 0], rd("zone")[..., 0] / 255.0
    h, w = shade.shape
    k = w / 960.0
    # fala brzegów: stała w parach klatek (jak rysowana „na dwójkach”), ta sama dla wszystkich trzech obrazów
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    free = np.clip(1.0 - np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / (6 * k), 0, 1)
    amp = k * (1 - free) * ((0.18 if kind == "lift" else 0.35) + 0.75 * blur(zone, 6 * k))
    ax = (noise(h, w, int(26 * k), seed) * 0.7 + noise(h, w, int(6 * k), seed + 1) * 0.5) * amp
    ay = (noise(h, w, int(26 * k), seed + 2) * 0.7 + noise(h, w, int(6 * k), seed + 3) * 0.5) * amp
    wob = lambda a: cv2.remap(a, x + ax, y + ay, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    rgb, shade, zone = blur(wob(rgb), 0.75 * k), blur(wob(shade), 0.75 * k), blur(wob(zone), 1.2 * k)
    seen = shade / 255.0
    # otoczenie: rozmycie ważone maską, plamy farby, pociągnięcia
    far = np.clip(np.hypot((x / w - 0.5) * 1.15, y / h - 0.5) * 1.5, 0, 1)
    env = np.clip(zone * 1.05 - seen, 0, 1)
    m = (env ** 2 + 1e-4)[..., None]
    soft = [blur(rgb * m, s * k) / blur(m[..., 0], s * k)[..., None] for s in (1.6, 4.0 * lk["blur"] + 1.0)]
    d = np.clip(far * 1.25 - 0.15, 0, 1)[..., None]
    back = soft[0] * (1 - d) + soft[1] * d
    # plamy pędzla (szerokie, poziome) i kłęby mgły, potem Kuwahara sklepuje je w farbę o miękkich brzegach
    dab = smear(noise(h, w, int(9 * k), 71), np.ones((h, w), np.float32), 0.25 * noise(h, w, w // 4, 9), 7, 2.6 * k)
    dab = np.clip(dab / (dab.std() + 1e-6), -2, 2)[..., None]
    fog = np.clip(noise(h, w, int(150 * k), 31) * 0.55 + noise(h, w, int(60 * k), 32) * 0.35 + 0.35
        + dab[..., 0] * 0.07, 0, 1.6)
    back = back * (1 + 0.05 * dab) + (FOG * lk["fog"] * 0.42) * (fog * np.clip(env, 0, 1))[..., None]
    back = kuwahara(back, int(round(6 * k)), 5.0)
    u, v = flow(back.mean(2), 5 * k)
    back = blur(smear(kuwahara(back, int(round(4 * k)), 5.0), u, v, 4, 1.0 * k), 0.9 * k)
    back = grade(back, lk["tint"]) * lk["dark"]
    # temat: farba tylko z bliska, bez gubienia druku
    near = kuwahara(rgb, int(round(2.4 * k))) * 0.7 + rgb * 0.3
    near = grade(near, 0.22)
    a = np.clip((env - 0.12) / 0.55, 0, 1)
    a = (a * a * (3 - 2 * a))[..., None]
    out = near * (1 - a) + back * a
    # miękka lampa: brzegi giną w mroku (nie tam, gdzie widać ekran gry – on wygasa razem z taśmą shade)
    vig = 1 - lk["vig"] * np.clip(far - 0.35, 0, 1) ** 1.3 * 1.5 * np.clip(zone * 1.2, 0, 1)
    out *= np.clip(vig, 0, 1)[..., None]
    out += noise(h, w, max(1, int(k)), 900 + i)[..., None] * 0.9 * (out.mean(2, keepdims=True) > 4)  # ziarno papieru
    # brzegi z cieniowaniem: tam, gdzie ekran widać w całości, scena ma być czarna
    out *= np.clip((1.0 - seen) * 40.0, 0, 1)[..., None]
    cv2.imwrite(str(dst / f"rgb_{i:03d}.png"), np.clip(out, 0, 255).astype(np.uint8)[..., ::-1])
    cv2.imwrite(str(dst / f"shade_{i:03d}.png"), np.clip(shade, 0, 255).astype(np.uint8))
    return i


def main():
    kind, src, dst = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    dst.mkdir(parents=True, exist_ok=True)
    only = {int(v) for v in sys.argv[4].split(",")} if len(sys.argv) > 4 else None
    ids = [int(f.stem[-3:]) for f in sorted(src.glob("rgb_*.png"))]
    cv2.setNumThreads(1)
    jobs = [(src, dst, kind, i, 100 + i // 2 * 10) for i in ids if only is None or i in only]
    with ProcessPoolExecutor(4) as ex:
        print("pomalowane:", len(list(ex.map(paint, jobs))))
    shutil.copy(src / "data.json", dst / "data.json")
    json.loads((dst / "data.json").read_text())


main()
