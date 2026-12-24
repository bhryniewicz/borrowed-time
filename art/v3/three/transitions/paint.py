#!/usr/bin/env python3
"""Malowanie klatek z render.mjs przed pack.py – żeby przejście wyglądało jak ilustracje gry, nie jak render.

python3 paint.py stamp|portcullis|descents <katalog klatek> <katalog wyników> [numery klatek]

Trzy obrazy na klatkę: rgb (scena bez ekranu), shade (ile widać ekranu × cień), zone (R: 0 = temat, 1 = otoczenie;
G: znak firmy; B: płaskie bryły). Wzór: ekrany postaci – ciemne sylwetki o strzępionych brzegach na fioletowej mgle.
Kolejno: brzegi postrzępione, wszystko sklepane w plamy pędzla (Kuwahara), jasność spłaszczona do kilku stopni, kolor
wyłącznie z ramp ilustracji (NIGHT, PAGE, REDS), mgła za tematem. Czytelny zostaje tylko znak firmy. Szum pędzla jest
przyklejony do kartki (macierze z data.json), więc nie migocze. rgb i shade dostają TĘ SAMĄ falę brzegów – ekran gry
nadal pasuje do kartki.
"""
import json
import shutil
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np

# Rampy z ilustracji gry (ekrany postaci, menu_office, Kręgi): jasność → kolor (RGB). Mało stopni, wszystko w fiolecie.
NIGHT = [[0, 0, 0], [13, 11, 18], [24, 20, 31], [38, 32, 46], [58, 48, 68], [82, 68, 92], [122, 104, 126], [160, 140, 156]]
PAGE = [[0, 0, 0], [22, 17, 26], [52, 42, 56], [92, 76, 92], [134, 114, 126], [172, 150, 154], [204, 182, 180],
    [218, 198, 194]]
REDS = [[0, 0, 0], [30, 12, 21], [62, 18, 29], [98, 22, 34], [136, 27, 36], [172, 32, 38], [206, 74, 70], [226, 160, 154]]
# Zgniła zieleń: okno w menu_office i mgła Piwnicy – tylko dla rodzajów z `green` (brama lochu).
GREENS = [[0, 0, 0], [14, 15, 19], [25, 32, 33], [38, 54, 47], [52, 78, 61], [68, 104, 74], [92, 134, 90], [138, 172, 126]]
MIST = np.array([74, 60, 88], np.float32)   # poświata mgły za sylwetką (jak za Rzeźnikiem)
# Siła na rodzaj (piksele przy klatce 960): strzępienie brzegów, promień pędzla tematu i otoczenia, mgła, winieta.
LOOK = {"stamp": {"rag": 2.3, "near": 4.5, "far": 8.0, "mist": 0.62, "glow": 0.75, "vig": 0.5, "anchor": True, "still": [10, 23]},
    "lift": {"rag": 1.0, "near": 2.0, "far": 7.0, "mist": 0.5, "glow": 0.25, "vig": 0.5, "anchor": False, "still": [8]},
    # green: rampa GREENS i zielona mgła za kratą; flat: ile plam jasności (mniej = gładziej); mgła jedzie z kamerą (fog)
    "portcullis": {"rag": 1.0, "near": 2.4, "far": 5.0, "mist": 0.3, "glow": 0.34, "vig": 0.5, "anchor": False, "still": [7],
        "green": True, "flat": 0.4, "blot": 0.55, "mist_col": [52, 52, 70], "glow_col": [52, 80, 62]},
    "descents": {"rag": 1.5, "near": 3.0, "far": 7.0, "mist": 0.4, "glow": 0.2, "vig": 0.4, "anchor": False, "still": []}}
STEPS = 7.0     # tyle plam jasności między czernią a bielą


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


def ramp(l, colors):
    r = np.array(colors, np.float32)
    return np.stack([np.interp(l, r.mean(1), r[:, c]) for c in range(3)], 2)


def masses(l, jitter, k=0.55):
    """Płaskie światło: jasność w kilku plamach o miękkich, postrzępionych granicach zamiast gładkiego cieniowania."""
    v = np.power(np.clip(l, 0, 255) / 255.0, 0.62) * STEPS + jitter
    f = np.floor(v)
    t = np.clip((v - f - 0.5) / 0.6 + 0.5, 0, 1)
    flat = f + t * t * (3 - 2 * t)
    return np.power(np.clip((v * (1 - k) + flat * k) / STEPS, 0, 1), 1 / 0.62) * 255.0


def field(shape, hom, cell, seed):
    """Szum przyklejony do kartki (macierz piksel → ekran gry), żeby pędzel jechał z papierem, a nie migotał na ekranie."""
    h, w = shape
    if hom is None:
        return noise(h, w, max(2, int(cell * w / 960)), seed)
    n = noise(2048, 2048, max(2, int(cell * 1.5)), seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    p = np.stack([(x + 0.5) / w, (y + 0.5) / h, np.ones_like(x)], 2) @ hom.T
    z = np.where(np.abs(p[..., 2]) < 1e-3, 1e-3, p[..., 2])
    fold = lambda v: np.float32(np.abs(v % 4094 - 2047))     # odbicie zamiast powtórki – bez szwu
    return cv2.remap(n, fold(p[..., 0] / z * 1920), fold(p[..., 1] / z * 1080), cv2.INTER_LINEAR)


def drift(shape, z, cell, seed):
    """Szum, w który wjeżdża kamera (z = droga w oktawach): dwie skale na zmianę, bez końca i bez wzoru stojącego w kadrze."""
    h, w = shape
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    c = cell * w / 960
    fold = lambda v: np.float32(np.abs(v % 1022 - 511))
    out, t = 0.0, z - np.floor(z)
    for o in (0, 1):
        s = 2.0 ** (t - o) * c / 8
        n = noise(512, 512, 8, seed + 100 * ((int(np.floor(z)) - o) % 7 + 1))
        g = cv2.remap(n, fold((x - w / 2) / s + 230), fold((y - h * 0.55) / s + 170), cv2.INTER_LINEAR)
        out = out + g * float(np.sin(np.pi / 2 * (1 - t if o == 0 else t)))
    return out


def paint(job):
    src, dst, kind, i, hom, lit, fog = job
    lk = LOOK[kind]
    rd = lambda n: cv2.imread(str(src / f"{n}_{i:03d}.png")).astype(np.float32)
    rgb, shade, z3 = rd("rgb")[..., ::-1].copy(), rd("shade")[..., 0], rd("zone") / 255.0
    h, w = shade.shape
    k = w / 960.0
    at = hom if lk["anchor"] else None
    f = lambda cell, seed: field((h, w), at, cell, seed)
    cloud = f if fog is None else lambda cell, seed: drift((h, w), fog, cell, seed)
    blotch, mist = lk.get("blot", 1.0), np.array(lk.get("mist_col", MIST), np.float32)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    # strzępione brzegi: ta sama fala dla obrazu i maski ekranu, znak firmy (keep) prawie bez niej
    keep0 = blur(cv2.dilate(z3[..., 1], np.ones((int(5 * k), int(5 * k)))), 3 * k)
    free = np.clip(1.0 - np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / (6 * k), 0, 1)
    amp = k * lk["rag"] * (1 - free) * (1 - 0.88 * np.clip(keep0, 0, 1)) * lit
    ax = (f(26, 1) * 0.55 + f(7, 2) * 0.75 + f(3, 3) * 0.35) * amp
    ay = (f(26, 4) * 0.55 + f(7, 5) * 0.75 + f(3, 6) * 0.35) * amp
    wob = lambda a: cv2.remap(a, x + ax, y + ay, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    rgb, z3 = wob(rgb), wob(z3)
    shade = blur(wob(shade), (0.6 + 0.9 * lit) * k)
    seen = shade / 255.0
    zone, keep, tool = blur(z3[..., 2], 1.2 * k), np.clip(blur(z3[..., 1], 1.0 * k) * 1.4, 0, 1), blur(z3[..., 0], 1.2 * k)
    env = np.clip(zone * 1.05 - seen, 0, 1)
    # otoczenie: rozmyte własnym światłem (temat nie wycieka), sklepane w plamy; temat: mniejszy pędzel
    m = (env ** 2 + 1e-4)[..., None]
    back = blur(rgb * m, 6.0 * k) / blur(m[..., 0], 6.0 * k)[..., None]
    solid = (np.minimum(1 - seen, np.clip(z3[..., 2] / 0.09, 0, 1)) + 1e-3)[..., None]     # czarna kartka nie brudzi farby obok
    near = blur(rgb * solid, 1.4 * k) / blur(solid[..., 0], 1.4 * k)[..., None]
    near = kuwahara(near, int(round(lk["near"] * k)), 5.0)
    a = np.clip((env - 0.12) / 0.55, 0, 1)
    a = blur(a * a * (3 - 2 * a), 1.5 * k)[..., None]
    art = near * (1 - a) + back * a
    # mgła: jaśniejsza tuż za dokumentem i stemplem, dalej kłęby gasnące w czerń
    subj = np.clip(1 - zone, 0, 1) * (1 - free)
    halo = np.clip(blur(subj, 46 * k) * 1.5, 0, 1) * np.clip(env, 0, 1)
    puff = np.clip((cloud(170, 31) * 0.4 + cloud(64, 32) * 0.3) * blotch + 0.62, 0, 1.5)
    art = art + mist * (lk["mist"] * (0.16 + 0.84 * halo) * puff * np.clip(env * 1.2, 0, 1) * (1 - 0.8 * tool))[..., None]
    u, v = flow(blur(art.mean(2), 1.5 * k), 6 * k)
    art = kuwahara(art, int(round(lk["far"] * k)), 4.0) * a + art * (1 - a)
    art = smear(art, u, v, 5, 1.1 * k)
    # płaskie światło w plamach i kolory ilustracji
    lum = art.mean(2)
    jit = smear((cloud(70, 41) * 0.13 + cloud(22, 42) * 0.09) * blotch, u, v, 7, 1.6 * k)   # granice plam ciągnięte jak pędzlem
    lum = blur(lum, 1.2 * k)
    lum = blur(masses(lum, jit, lk.get("flat", 0.55)), 1.3 * k)
    red = np.clip((art[..., 0] - np.maximum(art[..., 1], art[..., 2])) / (art[..., 0] + 10.0) * 2.6 - 0.75, 0, 1)
    red = blur(red, 1.5 * k)[..., None]
    paper = np.clip((1 - a[..., 0]) * (1 - tool), 0, 1)[..., None]
    cold = ramp(lum, NIGHT) * (1 - paper) + ramp(lum * 0.86, PAGE) * paper
    if lk.get("green"):
        gr = np.clip((art[..., 1] - np.maximum(art[..., 0], art[..., 2])) / (art[..., 1] + 10.0) * 3.6 - 0.12, 0, 1)
        gr = blur(gr, 3 * k)[..., None]
        cold = cold * (1 - gr) + ramp(lum * 1.05, GREENS) * gr
    out = cold * (1 - red) + ramp(lum * 1.12, REDS) * red
    # znak firmy: tusz miękki, ale czytelny – z ledwo zmiękczonej klatki, kolory z tych samych ramp
    if keep.max() > 0.02:
        ink = blur(rgb, 0.9 * k)
        r = np.clip((ink[..., 0] - ink[..., 1]) / (ink[..., 0] + 8.0) * 2.4 - 0.45, 0, 1)
        r = blur(np.clip((r + f(9, 51) * 0.05 - 0.32) / 0.36, 0, 1), 0.5 * k)[..., None]
        wet = ramp(np.clip(78 + f(60, 52) * 5, 50, 104) * np.clip(blur(ink[..., 0], 6 * k) / 175.0, 0.25, 1), REDS)
        sheet = ramp(blur(masses(blur(ink[..., 0], 5 * k) * 0.95, jit), 1.3 * k) * 0.86, PAGE)  # papier pod tuszem
        mark = sheet * (1 - r) + wet * r
        out = out * (1 - keep[..., None]) + mark * keep[..., None]
    # suche pociągnięcia i ziarno płótna, bez pikselowego szumu
    out *= (1 + (f(3, 61) * 0.012 + f(2, 62) * 0.012))[..., None]
    out *= np.clip((1.0 - seen) * 1.04, 0, 1)[..., None]     # ekran dokłada shader; tu tylko to, co obok niego
    # sylwetka stempla / kraty odcina się od ekranu mgłą za nią (dokładana na ekran, jak światło)
    behind = np.clip(blur(z3[..., 0], 20 * k) * 1.5, 0, 1) * np.clip(1 - tool * 1.3, 0, 1) * seen * lit
    out += np.array(lk.get("glow_col", MIST), np.float32) * (lk["glow"] * np.clip(puff, 0.3, 1.2) * behind)[..., None]
    far = np.clip(np.hypot((x / w - 0.5) * 1.15, y / h - 0.5) * 1.5, 0, 1)
    out *= (1 - lk["vig"] * np.clip(far - 0.35, 0, 1) ** 1.3 * 1.5 * np.clip(0.35 + zone, 0, 1) * lit)[..., None]
    cv2.imwrite(str(dst / f"rgb_{i:03d}.png"), np.clip(out, 0, 255).astype(np.uint8)[..., ::-1])
    cv2.imwrite(str(dst / f"shade_{i:03d}.png"), np.clip(shade, 0, 255).astype(np.uint8))
    return i


def main():
    kind, src, dst = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    dst.mkdir(parents=True, exist_ok=True)
    only = {int(v) for v in sys.argv[4].split(",")} if len(sys.argv) > 4 else None
    ids = [int(f.stem[-3:]) for f in sorted(src.glob("rgb_*.png"))]
    cv2.setNumThreads(1)
    d = json.loads((src / "data.json").read_text())
    n = (len(d["homs"]) - 1) // d["sub"]
    jobs = []
    for i in ids:
        if only is None or i in only:
            at = i * d["sub"] + 1 if i < n else LOOK[kind]["still"][i - n] * d["sub"]
            row = d["homs"][at]
            jobs.append((src, dst, kind, i, np.array(row[:9], np.float32).reshape(3, 3).T, row[9], d["fog"][at] if "fog" in d else None))
    with ProcessPoolExecutor(4) as ex:
        print("pomalowane:", len(list(ex.map(paint, jobs))))
    shutil.copy(src / "data.json", dst / "data.json")


main()
