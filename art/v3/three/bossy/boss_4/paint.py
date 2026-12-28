#!/usr/bin/env python3
"""Malowanie klatek podmalówki bossa 4: python3 paint.py <katalog klatek z render.mjs> <katalog wyników> [np. hit,die]

Plamy pędzla (Kuwahara + smuga), jasność w kilku stopniach, postrzępione miękkie brzegi, mgła u rąbka; potem krew
trafienia i rozpad w popiół. Pędzle z ../../transitions/paint.py (tylko czyta). Wynik: RGBA 480×500 (skala taśmy).
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np

SRC = Path(__file__).resolve().parents[2] / "transitions/paint.py"
_ns = {"__name__": "paint_lib", "__file__": str(SRC)}
cv2.setNumThreads(1)
exec(compile(SRC.read_text().rsplit("\nmain()", 1)[0], str(SRC), "exec"), _ns)  # bez uruchamiania main()
P = SimpleNamespace(**_ns)

KW, KH, FOOT = 480, 500, 462
MIST = np.array([86, 68, 98], np.float32)
BLOOD = np.array([[52, 8, 18], [96, 13, 25], [134, 26, 34]], np.float32)
RAG, BRUSH, FLAT = 1.25, 2.5, 0.6
FRAMES = {"idle": 8, "walk": 16, "hit": 4, "attack": 10, "die": 12}
ASH_FROM = 7                        # klatka śmierci, od której sypie się popiół


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def splash(h, w, k, at, drift, grow, n, seed, floor):
    """Krople i smugi krwi lecące z `at` (px taśmy); grow 0…1 = czas lotu."""
    r = np.random.default_rng(seed)
    m = np.zeros((h, w), np.float32)
    for _ in range(n):
        a, v, s = r.normal(drift, 0.6), r.uniform(20, 130), r.uniform(1.2, 5.0)
        tip = np.array([np.cos(a) * v * grow, -np.sin(a) * v * grow + 95 * grow * grow])
        tail = np.array([np.cos(a) * v * grow * 0.72, -np.sin(a) * v * grow * 0.72 + 95 * (grow * 0.72) ** 2])
        p, q = (np.array(at) + tip) * k, (np.array(at) + tail) * k
        p[1], q[1] = min(p[1], floor * k), min(q[1], floor * k)
        cv2.line(m, tuple(int(c * 8) for c in q), tuple(int(c * 8) for c in p), 1.0, max(1, int(s * k * (1.15 - grow * 0.5))), cv2.LINE_AA, 3)
        cv2.circle(m, tuple(int(c * 8) for c in p), int(s * k * 4.6), 1.0, -1, cv2.LINE_AA, 3)
    return m


def paint(job):
    src, dst, anim, i = job
    im = cv2.imread(str(src / f"{anim}_{i:02d}.png"), -1).astype(np.float32)
    rgb, al = im[..., 2::-1].copy(), (im[..., 3] > 60).astype(np.float32)
    gl = np.clip((255 - im[..., 3]) * 2, 0, 255) * al
    h, w = al.shape
    k = w / KW
    f = lambda cell, seed: P.noise(h, w, max(2, int(cell * k)), seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    # kolor rozlany poza sylwetkę, żeby pędzel nie wciągał czerni tła
    fill = P.blur(rgb * al[..., None], 5 * k) / (P.blur(al, 5 * k)[..., None] + 1e-3)
    art = rgb * al[..., None] + fill * (1 - al[..., None])
    art = np.where(P.blur(al, 5 * k)[..., None] > 0.004, art, 0)
    # brzegi jak pociągnięte pędzlem
    ax = (f(14, 1) * 0.6 + f(5, 2) * 0.8 + f(2.4, 3) * 0.4) * RAG * k * 0.62
    ay = (f(14, 4) * 0.6 + f(5, 5) * 0.8 + f(2.4, 6) * 0.4) * RAG * k * 0.62
    wob = lambda a: cv2.remap(a.astype(np.float32), np.float32(x + ax), np.float32(y + ay), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    keep = np.clip(P.blur(cv2.dilate(gl, np.ones((5, 5))), 2 * k) / 110.0, 0, 1)[..., None]
    fine = P.blur(art, 0.7 * k)
    art, al, gl = P.blur(wob(art), 0.45 * k), P.blur(wob(al), 0.75 * k), P.blur(gl, 0.8 * k)
    art = P.kuwahara(art, int(round(BRUSH * k)), 5.0)
    u, v = P.flow(P.blur(art.mean(2), 1.5 * k), 5 * k)
    art = P.smear(art, u, v, 3, 0.8 * k)
    art = art * (1 - keep) + (P.kuwahara(fine, 3, 4.0) * 0.6 + fine * 0.4) * keep
    lum = P.blur(art.mean(2), 0.8 * k)
    jit = P.smear(f(40, 41) * 0.16 + f(13, 42) * 0.13, u, v, 6, 1.4 * k)
    flat = P.blur(P.masses(lum, jit), 0.9 * k)
    art = art * np.clip((lum * (1 - FLAT) + flat * FLAT + 0.5) / (lum + 0.5), 0.5, 1.7)[..., None]
    art += np.clip(art - P.blur(art, 2.2 * k), -26, 26) * 0.55     # odzysk krawędzi plam
    # suche pociągnięcia i przygaszenie barwy jak na ilustracji
    dry = P.smear(f(2.2, 61), u, v, 5, 1.2 * k)
    art *= (1 + dry * 0.05 * (1 - keep[..., 0]))[..., None]
    grey = art.mean(2, keepdims=True)
    art = grey + (art - grey) * (0.92 + 0.18 * keep)
    # sala rozjaśnia figury (creature.gdshader), więc cień idzie w dół: ciemna bryła, jaśniejsze szpony, dzwony i pysk
    l2 = P.blur(art.mean(2), 0.6 * k)
    art *= (0.52 + 0.56 * smooth(l2, 34, 122) * (1 - keep[..., 0]) + 0.48 * keep[..., 0])[..., None]
    edge = 1 - smooth(P.blur(al, 2.6 * k), 0.45, 0.95)
    art *= (1 - 0.30 * edge)[..., None]                       # ciemniejszy brzeg plamy, bez kreski
    # mgła u rąbka: kłęby wchodzą na szatę i trochę obok niej; w pętlach faza wraca do początku
    ph = 2 * np.pi * i / FRAMES[anim]
    dx, dy = np.cos(ph) * 9 * k, np.sin(ph) * 5 * k
    puff = P.noise(h + 80, w + 80, int(34 * k), 31) * 0.6 + P.noise(h + 80, w + 80, int(13 * k), 32) * 0.4
    puff = cv2.remap(puff.astype(np.float32), np.float32(x + 40 + dx), np.float32(y + 40 + dy), cv2.INTER_LINEAR)
    puff = smooth(puff, -0.9, 1.5)
    low = smooth(y / k, FOOT - 105, FOOT - 6)
    art = art + (MIST - art) * (low * puff * 0.45)[..., None]
    wide = np.exp(-(((x / k - KW * 0.5) / 105) ** 2 + ((y / k - FOOT + 14) / 21) ** 2) * 1.3)
    haze = wide * (0.25 + 0.75 * puff) * 0.40
    if anim == "die":
        haze *= max(0.0, 1 - max(0, i - 8) / 3)
    a = al ** 1.05
    out = art * a[..., None] + MIST * (haze * (1 - a))[..., None]     # premultiplied
    a = a + haze * (1 - a)
    # poświata oczu
    halo = P.blur(gl, 7 * k) / 255.0
    out += np.array([70, 150, 46], np.float32) * (halo * 1.1 * al)[..., None]
    # krew
    ink = np.zeros((h, w), np.float32)
    if anim == "hit":
        ink = splash(h, w, k, (232, 215), 2.55, [0.35, 0.7, 1.0, 1.3][i], [26, 30, 24, 12][i], 11, FOOT)
    elif anim == "die" and i <= 7:
        ink = splash(h, w, k, (235, 215 + i * 14), 1.7, 0.35 + 0.17 * i, 34 if i < 5 else 18, 23, FOOT)
    if anim == "die" and i >= 4:
        g = min(1.0, (i - 3) / 4)
        blob = 1 - np.hypot((x / k - 250) / (128 * g), (y / k - FOOT + 4) / (24 * g))
        pool = P.blur(smooth(blob + f(30, 71) * 0.10 + f(11, 72) * 0.05, 0.02, 0.16), 1.2 * k) * max(0.0, 1 - max(0, i - 9) / 2)
        wet = BLOOD[0] * 0.8 + (BLOOD[1] - BLOOD[0]) * (0.45 + 0.3 * smooth(f(24, 73), -1, 1.5))[..., None]
        base = pool[..., None] * (1 - a[..., None])          # kałuża leży pod ciałem
        out, a = out + wet * base, a + base[..., 0]
    if ink.max() > 0:
        ink = P.blur(np.clip(wob(ink), 0, 1), 0.7 * k)
        t = np.clip(0.45 + f(7, 81) * 0.22, 0, 1) * 2
        lo = np.clip(t, 0, 1)[..., None]
        hi = np.clip(t - 1, 0, 1)[..., None]
        col = BLOOD[0] * (1 - lo) + BLOOD[1] * lo * (1 - hi) + BLOOD[2] * hi
        out, a = out * (1 - ink[..., None]) + col * ink[..., None], a + ink * (1 - a)
    # rozpad w popiół: dziury rosną od góry, drobiny lecą w górę
    if anim == "die" and i >= ASH_FROM:
        g = (i - ASH_FROM + 1) / (FRAMES["die"] - ASH_FROM)
        n = P.blur(f(20, 91) * 0.27 + f(8, 92) * 0.13, 1.5 * k) + (y / k - (FOOT - 110)) / 260
        left = smooth(n, g * 1.75 - 1.0, g * 1.75 - 0.72)
        glowing = left * (1 - smooth(n, g * 1.75 - 0.70, g * 1.75 - 0.45)) * a
        out = out * left[..., None] + np.array([84, 30, 44], np.float32) * (glowing * 0.22)[..., None]
        a = a * left
        r = np.random.default_rng(5)
        ash = np.zeros((h, w), np.float32)
        for _ in range(170):
            px, py, s, t0 = r.normal(245, 62), r.uniform(FOOT - 190, FOOT - 10), r.uniform(0.7, 2.6), r.uniform(0, 0.7)
            if g < t0:
                continue
            q = (px + (g - t0) * 46 + 7 * np.sin(px + g * 5), py - (g - t0) * 150)
            cv2.circle(ash, (int(q[0] * k * 8), int(q[1] * k * 8)), int(s * k * 8 * (1.2 - (g - t0))), 1 - (g - t0) * 0.7, -1, cv2.LINE_AA, 3)
        ash = P.blur(ash, 0.6 * k) * (1.0 if g < 1 else 0.5)
        out = out * (1 - ash[..., None]) + np.array([62, 50, 70], np.float32) * ash[..., None]
        a = a + ash * (1 - a)
    px = cv2.resize(np.dstack([out, a * 255]).astype(np.float32), (KW, KH), interpolation=cv2.INTER_AREA)
    aa = np.clip(px[..., 3:4] / 255.0, 0, 1)
    col = np.where(aa > 0.004, px[..., :3] / np.maximum(aa, 0.004), 0)
    aa[aa < 0.012] = 0
    res = np.dstack([np.clip(col, 0, 255)[..., ::-1], aa * 255])
    cv2.imwrite(str(dst / f"{anim}_{i:02d}.png"), (res + 0.5).astype(np.uint8))
    return i


def main():
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    dst.mkdir(parents=True, exist_ok=True)
    cv2.setNumThreads(1)
    jobs = [(src, dst, a, i) for a, n in FRAMES.items() for i in range(n) if (len(sys.argv) < 4 or a in sys.argv[3]) and (src / f"{a}_{i:02d}.png").exists()]
    with ProcessPoolExecutor(3) as ex:
        print("pomalowane:", len(list(ex.map(paint, jobs))))


main()
