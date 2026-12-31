#!/usr/bin/env python3
"""Matowe znaki umiejętności Pana 777 (boss_fx_triple_seven_*): płaskie 3 tony i gruby kontur jak na taśmach figury.
python3 mat_fx.py <katalog wyników> [--gra]   Wymiary, okna bębnów, oś i obuch młota jak w bossy/boss_7/fx/ (stary wygląd);
rysunek w układzie tamtej sceny: 1024×1024, ±5,12 jednostki, y w górę. `w` = grubość konturu w px tego układu."""
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw

S = 2                                                                       # nadpróbkowanie
N = 1024 * S
ROOT = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../../../..')
hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
INK = '#0d0b12'
IRON, COPPER, STEEL, RED = ('#33263a', '#543f53', '#78606f'), ('#4d2531', '#8f4c50', '#c68475'), ('#4a4152', '#7b6f80', '#ab9fab'), ('#6a1622', '#b02a33', '#dc4f49')
WOOD, GOLD, GOLD_D, CREAM = ('#3f2026', '#6b3b3a', '#925a4c'), ('#94602f', '#d29a4e', '#f3cd84'), ('#5b2f28', '#7c4630', '#94582f'), ('#d99a86', '#ffd9b8', '#fff0dc')
SEVEN = [(-1.5, 1.9), (1.6, 1.9), (1.6, 1.0), (.35, -2.0), (-.95, -2.0), (.3, .75), (-.75, .75), (-.95, .35), (-1.5, .35)]
WIN = [(x - 1.08, -2.15, x + 1.08, 2.15) for x in (-2.45, 0, 2.45)]


class Rys:
    def __init__(self, w, k=1.):
        self.w, self.k, self.img, self.a = w * S, k, np.zeros((N, N, 3), np.float32), np.zeros((N, N), bool)

    def p(self, pts):
        return [(N / 2 + x * self.k * 100 * S, N / 2 - y * self.k * 100 * S) for x, y in pts]

    def maska(self, f):
        im = Image.new('L', (N, N), 0)
        f(ImageDraw.Draw(im))
        return np.asarray(im) > 0

    def wielokat(self, *P):
        return self.maska(lambda d: [d.polygon(self.p(q), fill=255) for q in P])

    def kolo(self, x, y, r, ry=None):
        ry = ry or r
        return self.maska(lambda d: d.ellipse(self.p([(x - r, y + ry), (x + r, y - ry)]), fill=255))

    def pret(self, P, r):
        """Pręt o stałej grubości wzdłuż łamanej, zaokrąglone końce."""
        q, px = self.p(P), r * self.k * 100 * S
        def f(d):
            d.line(q, fill=255, width=int(px * 2), joint='curve')
            [d.ellipse((x - px, y - px, x + px, y + px), fill=255) for x, y in (q[0], q[-1])]
        return self.maska(f)

    def kladz(self, m, tony, swiatlo=.16, cien=.24, kontur=1., gdzie=None):
        """Bryła: kontur wokół, cień z prawej i od dołu, światło z lewej i od góry (jednostki sceny)."""
        if gdzie is not None:
            m = m & gdzie
        if kontur:
            r = max(1, int(self.w * kontur / 2))
            ring = cv2.dilate(m.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))) > 0
            if gdzie is not None:
                ring &= gdzie
            self.img[ring], self.a = hx(INK), self.a | ring
        self.img[m] = hx(tony[1])
        for t, c, s in ((cien, tony[0], -1), (swiatlo, tony[2], 1)):
            d = int(t * self.k * 100 * S)
            if d:
                q = cv2.warpAffine(m.astype(np.uint8), np.float32([[1, 0, s * d * .7], [0, 1, s * d]]), (N, N), flags=cv2.INTER_NEAREST) > 0
                self.img[m & ~q] = hx(c)
        self.a |= m
        return m

    def obrot(self, P, x=0, y=0, r=0, k=1., kx=1.):
        c, s = np.cos(r), np.sin(r)
        return [(x + (a * kx * c - b * s) * k, y + (a * kx * s + b * c) * k) for a, b in P]

    def png(self, w):
        c = np.dstack([self.img * self.a[..., None], self.a.astype(np.float32)])
        return cv2.resize(c, (w, w), interpolation=cv2.INTER_AREA)


def rama(w, ikona=False):
    r = Rys(w, .93)
    okna = r.wielokat(*[[(a, b), (c, b), (c, d), (a, d)] for a, b, c, d in WIN])
    luk = lambda s: [(x, s * (3.42 - .67 * (x / 4.8) ** 2)) for x in np.linspace(-4.8, 4.8, 40)]
    r.kladz(r.wielokat([(-2, 3.2), (-1.5, 3.95), (-.7, 4.1), (0, 4.95), (.7, 4.1), (1.5, 3.95), (2, 3.2)]), IRON)
    r.kladz(r.wielokat([(-1.8, -3.2), (1.8, -3.2), (1.3, -4.5), (.4, -4.9), (-.4, -4.9), (-1.3, -4.5)]), IRON)
    r.kladz(r.wielokat([(-4.35, -3.1), (4.35, -3.1), (4.55, 0), (4.35, 2.95), (-4.35, 2.95), (-4.55, 0)]), IRON, .22, .3)
    r.kladz(r.wielokat([(-3.85, -2.47), (3.85, -2.47), (3.85, 2.47), (-3.85, 2.47)]), COPPER, .14, .14)
    for s in (1, -1):
        r.kladz(r.pret(luk(s), .34), COPPER)
        for x in (-4.8, 4.8):
            r.kladz(r.kolo(x, 2.75 * s, .46), STEEL)
    r.kladz(r.kolo(0, 4.08, .46), RED)
    if not ikona:
        r.kladz(r.wielokat([(-.95, -3.72), (.95, -3.72), (.75, -4.3), (-.75, -4.3)]), ('#c8362f', '#f4713c', '#ffc070'), .12, .14)
    # okna: przezroczyste na wylot (pod ramą kręcą się bębny), kontur na ich brzegu
    kr = cv2.dilate(okna.astype(np.uint8), np.ones((int(r.w * .7) | 1,) * 2)) > 0
    r.img[kr] = hx(INK)
    r.a &= ~okna
    if ikona:
        r.a |= okna
        r.img[okna] = hx('#b52c38')
        for x in (-2.45, 0, 2.45):
            r.kladz(r.wielokat(r.obrot(SEVEN, x, 0, k=.72)), CREAM, 0, 0, .5)
    return r


def moneta(w, obrot=0., siodemka=True):
    """Żeton w obrocie: spłaszczona tarcza z rantem."""
    r, c = Rys(w), max(.16, abs(np.cos(obrot)))
    g = .75 * np.sin(obrot)
    if abs(g) > .05:
        r.kladz(r.kolo(g, 0, 4.2 * c, 4.2) | r.kolo(g / 2, 0, 4.2 * c, 4.2), GOLD_D, 0, 0)
    r.kladz(r.kolo(-g / 2, 0, 4.2 * c, 4.2), GOLD, .5, .6)
    if c > .3:
        r.kladz(r.kolo(-g / 2, 0, 2.95 * c, 2.95), GOLD_D, 0, .4, .6)
        if siodemka:
            r.kladz(r.wielokat(r.obrot(SEVEN, -g / 2, 0, k=1.12, kx=c)), GOLD, 0, 0, 0)
    return r


def mlotek(w):
    r, o = Rys(w), dict(x=.1, y=-.2, r=.7)
    q = lambda P: r.wielokat(r.obrot(P, **o))
    r.kladz(q([(-.5, -4.8), (.5, -4.8), (.5, 2.2), (-.5, 2.2)]), WOOD, .3, .3)
    r.kladz(q([(-2.9, .8), (2.9, .8), (2.9, 3.6), (-2.9, 3.6)]), STEEL, .5, .5)
    for x in (-2.2, 2.2):
        r.kladz(q([(x - .32, .6), (x + .32, .6), (x + .32, 3.8), (x - .32, 3.8)]), COPPER, 0, 0, .6)
    return r


def siodemka(w):
    r = Rys(w)
    r.kladz(r.wielokat(r.obrot(SEVEN, k=2.05)), CREAM, .22, .34)
    return r


def mlot(w):
    """Obuch z lewej bije spodem (y = -2,9), trzonek do osi obrotu (4,6; 0)."""
    r = Rys(w)
    r.kladz(r.wielokat([(-1.2, -.5), (4.4, -.46), (4.4, .46), (-1.2, .5)]), WOOD, .2, .26)
    r.kladz(r.wielokat([(2.3, -.58), (3.7, -.58), (3.7, .58), (2.3, .58)]), COPPER, .18, .24)
    r.kladz(r.kolo(4.28, 0, .66), RED)
    r.kladz(r.wielokat([(-3.6, -2.1), (-1.1, -2.1), (-1.1, 2.1), (-3.6, 2.1)]), IRON, .2, .3)
    for s in (1, -1):
        r.kladz(r.wielokat([(-4.0, s * 2.8), (-.75, s * 2.8), (-.9, s * 1.85), (-3.85, s * 1.85)]), STEEL, .22, .26)
    r.kladz(r.wielokat(r.obrot(SEVEN, -2.36, 0, k=.72)), CREAM, 0, .12, .7)
    return r


def piers(w):
    r = Rys(w)
    for x in (-1, 1):                                                       # skrzydła drzwiczek
        r.kladz(r.wielokat([(3.5 * x, -3.2), (4.9 * x, -3.45), (4.9 * x, 3.45), (3.5 * x, 3.2)]), COPPER, .2, .2)
    r.kladz(r.wielokat([(-3.7, -3.5), (3.7, -3.5), (3.7, 3.5), (-3.7, 3.5)]), IRON, .24, .3)
    r.kladz(r.wielokat([(-2.9, -2.75), (2.9, -2.75), (2.9, 2.75), (-2.9, 2.75)]), ('#3a0c18', '#5a1420', '#5a1420'), 0, .5)
    for i in range(9):                                                      # płomienne kolce wokół serca
        a = i / 9 * 2 * np.pi + .2
        r.kladz(r.wielokat(r.obrot([(-.34, 0), (.34, 0), (0, 1.15)], np.cos(a) * 3.2, np.sin(a) * 3.2, a + np.pi / 2)), ('#f4713c', '#ffc070', '#ffc070'), 0, 0, .6)
    for P in ([(-.35, 1.5), (-.75, 2.8)], [(.4, 1.5), (.65, 2.95)], [(1.0, 1.2), (1.9, 1.9)]):   # naczynia
        r.kladz(r.pret(P, .36), COPPER, .14, .16)
    r.kladz(r.wielokat(*[[(x + a * np.cos(t), y + b * np.sin(t)) for t in np.linspace(0, 6.283, 60)] for x, y, a, b in ((-.72, .5, 1.4, 1.55), (.75, .45, 1.3, 1.5))],
                       [(-2.09, .2), (2.02, .2), (1.78, -.5), (1.3, -1.25), (.65, -2.0), (.02, -2.55), (-.62, -2.0), (-1.3, -1.25), (-1.82, -.5)]), RED, .34, .5)
    for P in ([(-1.1, .75), (-.4, .1), (-.15, -.9), (.2, -1.6)], [(1.1, .8), (.45, .15), (.1, -.35)]):
        r.kladz(r.pret(P, .13), ('#ffb871',) * 3, 0, 0, 0)
    return r


def zapisz(f, im):
    a = im[..., 3:]
    c = im[..., :3] / np.maximum(a, 1e-3)
    m = (im[..., 3] > .004).astype(np.float32)                              # barwa sąsiadów pod przezroczystością – bez obwódek
    s = cv2.GaussianBlur(c * m[..., None], (0, 0), 2) / np.maximum(cv2.GaussianBlur(m, (0, 0), 2), 1e-3)[..., None]
    c = np.where(m[..., None] > 0, c, s)
    Image.fromarray(np.uint8(np.clip(np.dstack([c, a]), 0, 1) * 255 + .5)).save(f, optimize=True)
    print(os.path.basename(f), im.shape[1], im.shape[0])


if __name__ == '__main__':
    out = ROOT + '/assets/sprites/v3/boss_fx' if '--gra' in sys.argv else sys.argv[1]
    os.makedirs(out, exist_ok=True)
    pasek = np.vstack([np.pad(q.png(164), ((14, 14), (14, 14), (0, 0))) for q in (moneta(36), mlotek(36), siodemka(36))])
    for n, im in {'frame': rama(15).png(512), 'reel': pasek, 'chip': np.hstack([moneta(46, t).png(96) for t in (0, .7, 1.35, -.7)]), 'icon': rama(34, True).png(96),
                  'hammer': mlot(17).png(384), 'open': piers(22).png(384), 'icon_hammer': mlotek(50).png(96), 'icon_seven': siodemka(50).png(96)}.items():
        zapisz(f'{out}/boss_fx_triple_seven_{n}.png', im)
