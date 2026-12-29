#!/usr/bin/env python3
"""Biała aura anioła: osobna warstwa POD figurą, płaskie plamy w kilku stałych kryciach, twardy brzeg (bez rozmycia).
A – poświata idąca za sylwetką klatki; B – świetlista mandorla z promieniami za postacią. ph 0..1 = faza pulsu (pętla), moc 0..1 = gaśnie w śmierci.
python3 aura.py <klatka gry.png> <A.png> <B.png> [ph] [moc]   (kadr jak klatka: 928×672, stopy 448, 624)"""
import sys
import cv2, numpy as np
from PIL import Image
from paint import vn, hx, FW, FH
TAU = 2 * np.pi; X, Y = np.meshgrid(np.arange(FW, dtype=np.float32), np.arange(FH, dtype=np.float32)); CX, CY = 448., 352.  # środek: pierś, nad kryształem
# barwa i krycie kolejnych stopni, od zewnątrz do środka
STOP_A = [('#c2d4f0', .22), ('#dce8fa', .44), ('#fafcff', .82)]; STOP_B = [('#6f8cc8', .24), ('#8fb0e4', .36), ('#bcd6f6', .50), ('#e2effd', .68), ('#f8fbff', .88)]


def stopnie(f, S):
    o = np.zeros((FH, FW, 4), np.uint8)
    for k, (c, a) in enumerate(S): g = f > k; o[g] = (*hx(c).astype(int), int(a * 255))
    return o


def loop(x, y, ph, sd):   # szum płynący w górę bez szwu
    return vn(x, y + ph * 3, sd) * (1 - ph) + vn(x, y + (ph - 1) * 3, sd) * ph


def aura_a(alfa, ph=0., moc=1.):
    a = cv2.morphologyEx((alfa > 0).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)); d = cv2.distanceTransform(1 - a, cv2.DIST_L2, 5) + (loop(X / 13, Y / 13, ph, 5) - .5) * 9 + (loop(X / 5, Y / 5, ph, 6) - .5) * 3
    p = moc * (1 + .14 * np.sin(TAU * ph)); return stopnie((d < 24 * p).astype(int) + (d < 13 * p) + (d < 5.5 * p) if moc > .02 else np.zeros_like(d), STOP_A)


def aura_b(ph=0., moc=1.):
    if moc < .02: return np.zeros((FH, FW, 4), np.uint8)
    p = moc * (1 + .04 * np.sin(TAU * ph)); x, y = X - CX, Y - CY; b, h = 196 * p, 232 * p       # migdał = część wspólna dwóch kół
    R = (h * h + b * b) / (2 * b); m = (R - np.maximum(np.hypot(x - (R - b), y), np.hypot(x + (R - b), y))) / b       # 0 na brzegu, 1 w środku
    n = 36; g = np.arctan2(y / h, x / b) / TAU * n; i = np.floor(g).astype(int) % n; f = np.abs(g % 1 - .5) * 2; L = np.where(i % 2, .30, .16) * (1 + .18 * np.sin(TAU * (ph + i * .37)))
    ray = (m <= -.045) & (-m - .045 < L * (1 - f / .62))                                          # proste, płaskie promienie za przerwą od brzegu
    k = m + (loop(X / 21, Y / 21, ph, 7) - .5) * .13                                                # w środku plamy światła, nierówne, im bliżej głowy tym jaśniej
    k = k - .35 * np.clip((y - 20) / h, 0, 1); s = (m > 0).astype(int) * 2 + (m > 0) * ((k > .10).astype(int) + (k > .27) + (k > .50)); s = np.where(ray, 1, s)
    s = np.where((m > .02) & (m < .05), 4, s); return stopnie(s, STOP_B)

if __name__ == '__main__':
    k, a, b = sys.argv[1:4]; ph, moc = [float(v) for v in (sys.argv[4:6] + ['0', '1'][len(sys.argv[4:6]):])]
    Image.fromarray(aura_a(np.asarray(Image.open(k))[..., 3], ph, moc)).save(a); Image.fromarray(aura_b(ph, moc)).save(b)
