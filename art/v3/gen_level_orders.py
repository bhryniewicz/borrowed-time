#!/usr/bin/env python3
"""Teczki Kręgów i druki zleceń – ekran wyboru poziomu (Grafik, 21.12.2026 – ROBOCZE).

Wyjście (assets/ui/level_select/), każda grafika z marginesem M = 12 px na cień:
  level_folder.png        364×412 – otwarta teczka: ciemny, zgaszony karton, zakładka po lewej,
  level_folder_doc.png    178×174 – dokument schowany w teczce; gra rysuje go pod spodem i wysuwa u góry po prawej,
  level_folder_sealed.png 364×412 – teczka zaplombowana: ciemny karton, sznur na krzyż przez środek,
  level_order_sheet.png   564×804 – pionowy druk zlecenia (papier jak undevil_work_order), bez tekstów.
Teksty, mini art, pieczątki i kłódkę rysuje gra.
Użycie: python3 art/v3/gen_level_orders.py
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets/ui/level_select"
M = 12


def noise(w, h, s, seed):
    g = np.random.default_rng(seed).random((int(h / s) + 4, int(w / s) + 4)).astype(np.float32)
    return cv2.resize(g, None, fx=s, fy=s, interpolation=cv2.INTER_CUBIC)[:h, :w]


def fbm(w, h, s, seed, octaves=4):
    v, a, tot = 0, 1.0, 0.0
    for k in range(octaves):
        v = v + a * noise(w, h, max(1.5, s / 2 ** k), seed + k * 13)
        tot += a
        a *= 0.55
    return v / tot


def grid(w, h):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return xx, yy


def box(xx, yy, x0, y0, x1, y1):
    """Odległość do środka prostokąta (dodatnia w środku)."""
    return np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy))


def over(dst, src_rgb, src_a):
    """Nakłada kolor z kryciem na [rgb, a] (alfa prosta)."""
    rgb, a = dst
    out = src_a + a * (1 - src_a)
    k = np.where(out > 1e-4, src_a / np.maximum(out, 1e-4), 0)[..., None]
    return src_rgb * k + rgb * (1 - k), out


def shadow(a, dx=5, dy=7, blur=3.0, k=0.62):
    s = cv2.warpAffine(a, np.float32([[1, 0, dx], [0, 1, dy]]), (a.shape[1], a.shape[0]))
    return cv2.GaussianBlur(s, (0, 0), blur) * k


def save(name, layers, shape):
    dst = (np.zeros(shape + (3,), np.float32), np.zeros(shape, np.float32))
    for rgb, a in layers:
        dst = over(dst, np.asarray(rgb, np.float32) * np.ones(shape + (3,), np.float32), np.clip(a, 0, 1))
    img = np.dstack([np.clip(dst[0], 0, 1), np.clip(dst[1], 0, 1)])
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / name, optimize=True)
    print(name)


def card(w, h, d, tint, seed, lum=1.0):
    """Karton: włókna, przetarcia na krawędzi, światło z góry-lewej."""
    f = fbm(w, h, 110, seed)
    fine = noise(w, h, 2, seed + 1) * 0.5 + noise(w, h, 6, seed + 2) * 0.5
    v = 0.86 + 0.30 * (f - 0.5) + 0.10 * (fine - 0.5)
    v *= 1 - 0.30 * np.exp(-np.clip(d, 0, None) / 26)
    v = v + 0.20 * np.exp(-((d - 1.5) / 1.3) ** 2)  # jaśniejsze przetarcie krawędzi
    xx, yy = grid(w, h)
    v *= 1.08 - 0.20 * (xx / w * 0.4 + yy / h * 0.6)
    return (v * lum)[..., None] * np.array(tint, np.float32)


def folder(sealed):
    w, h = 340 + 2 * M, 388 + 2 * M
    xx, yy = grid(w, h)
    wob = 1.6 * (noise(w, h, 22, 5) - 0.5)
    tab = np.minimum(box(xx, yy, M + 10, M, M + 156, M + 60), (xx - M - 10) * 0.8 + (yy - M) * 0.6 - 5)
    tab = np.minimum(tab, (M + 156 - xx) * 0.8 + (yy - M) * 0.6 - 5)
    body = box(xx, yy, M, M + 32, M + 340, M + 388) + wob
    back = np.maximum(tab, body)
    a = np.clip(back / 1.2, 0, 1)
    tint = (0.30, 0.285, 0.33) if sealed else (0.285, 0.225, 0.24)
    layers = [((0, 0, 0), shadow(a)), (card(w, h, back, tint, 41 if sealed else 31), a)]
    if not sealed:
        layers.append(((0.08, 0.05, 0.06), 0.45 * np.exp(-((yy - M - 36) / 1.4) ** 2) * a))
    else:
        for c0, ax in ((M + 170, xx), (M + 210, yy)):  # sznur na krzyż
            d = np.abs(ax - c0)
            other = yy if ax is xx else xx
            on = a * np.clip(body, 0, 1)
            layers.append(((0, 0, 0), 0.5 * np.clip((9 - np.abs(ax - c0 - 3)) / 4, 0, 1) * on))
            tw = 0.5 + 0.5 * np.sin((other + (ax - c0) * 1.4) * 0.75)
            rope = (0.34 + 0.30 * tw) * np.clip(1 - (d / 6.5) ** 2, 0, 1) ** 0.5
            layers.append((rope[..., None] * np.array([1.0, 0.80, 0.76]), np.clip(5.5 - d, 0, 1) * on))
    save("level_folder_sealed.png" if sealed else "level_folder.png", layers, (h, w))


def doc():
    """Kartka z zapisanymi wierszami; dół chowa się za okładką."""
    w, h = 154 + 2 * M, 150 + 2 * M
    xx, yy = grid(w, h)
    d = box(xx, yy, M, M, M + 154, M + 150) + 1.2 * (noise(w, h, 14, 61) - 0.5)
    a = np.clip(d / 1.2, 0, 1)
    layers = [((0, 0, 0), shadow(a)), (card(w, h, d, (0.60, 0.50, 0.49), 62), a)]
    for k, n in enumerate((60, 126, 112, 122, 90, 118)):  # nagłówek i wiersze pisma
        y0 = M + 9 + k * 9
        on = np.clip(box(xx, yy, M + 14, y0, M + 14 + n, y0 + (4 if k == 0 else 2)), 0, 1)
        gaps = 1.0 if k == 0 else (noise(w, h, 7, 70 + k) > 0.30)
        layers.append(((0.35, 0.10, 0.12) if k == 0 else (0.16, 0.13, 0.15), 0.8 * on * gaps))
    save("level_folder_doc.png", layers, (h, w))


def sheet():
    w, h = 540 + 2 * M, 780 + 2 * M
    xx, yy = grid(w, h)
    e = 4 + 5 * (fbm(w, h, 60, 21) - 0.5) * 2 + 2 * noise(w, h, 5, 22)
    d = box(xx, yy, M, M, M + 540, M + 780) - e
    a = np.clip(d / 1.4, 0, 1)
    fine = noise(w, h, 2.2, 24) * 0.5 + noise(w, h, 7, 25) * 0.5
    v = 0.80 + 0.16 * (fbm(w, h, 170, 23) - 0.5) + 0.05 * (fine - 0.5)
    v *= 1 - 0.34 * np.exp(-np.clip(d, 0, None) / 26)
    for y0 in (M + 262, M + 528):  # dwa zagięcia
        c = y0 + 2 * np.sin(xx / 90 + y0)
        v *= 1 - 0.08 * np.exp(-((yy - c) / 2.2) ** 2)
        v *= 1 + 0.05 * np.exp(-((yy - c - 4) / 2.5) ** 2)
    rgb = v[..., None] * np.array([1.0, 0.885, 0.855])
    layers = [((0, 0, 0), shadow(a)), (rgb, a)]
    save("level_order_sheet.png", layers, (h, w))


if __name__ == "__main__":
    folder(False)
    folder(True)
    doc()
    sheet()
