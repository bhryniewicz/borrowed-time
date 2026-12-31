"""Matowy malunek Pana 777 (../MAT.md, krok 3): symbole na bębnach, oczy, lampki, żar wypłaty, zielone światło na rondzie.
Wszystko płasko: 2–3 barwy, twarde granice. Kanały c: bęben (rozmazanie, v, obrót w symbolach, x); rondo (u, v, kąt, promień); reszta (–, –, x, y) [j.]."""
import json
import os
import subprocess

import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
POZA = json.loads(subprocess.run(['node', HERE + '/poza.mjs'], capture_output=True, text=True, check=True).stdout)
RED = ['#7a1c2a', '#b52c38', '#e24a48']            # pole bębna: górny i dolny skraj, środek linii
SEP, SEVEN, EDGE = '#5a1420', '#3a0c18', '#ffd9b8'
BAR, BAR2, COIN, COIN2 = '#5e1622', '#e88a6c', '#e0a45c', '#8a4a30'
EYE = ['#46b558', '#9bea8e', '#ecffd8']
LAMP = ['#8e2430', '#ffb871']
EMBER = ['#5a1420', '#c8362f', '#f4713c', '#ffc070']
LIP = ['#3f7a4c', '#7fcf80']


def _wzory():
    """Symbole 40×48 px, ×16: siódemka, sztabka, moneta – 0 tło, 1 brzeg, 2 kształt, 3 drugi ton."""
    out = []
    for k in range(3):
        im = Image.new('L', (640, 768), 0)
        d = ImageDraw.Draw(im)
        p = lambda *q: [(x * 16, y * 16) for x, y in q]
        if k == 0:
            d.polygon(p((6, 8), (34, 8), (34, 16), (25, 28), (22, 41), (11, 41), (14, 28), (22, 17), (13, 17), (13, 21), (6, 21)), fill=255)
        if k == 1:
            d.rounded_rectangle(p((6, 15), (34, 33)), 32, fill=255)
        if k == 2:
            d.ellipse(p((8, 12), (32, 36)), fill=255)
        a = np.asarray(im) > 0
        o = a * 2
        if k == 0:
            o[(cv2.dilate(a.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (55, 55))) > 0) & ~a] = 1
        if k == 1:
            o[21 * 16:27 * 16, 10 * 16:30 * 16] = 3
        if k == 2:
            y, x = np.mgrid[0:768, 0:640] / 16
            o[np.hypot(x - 20, y - 24) < 6.5] = 3
        out.append(o)
    return np.stack(out)


WZ = _wzory()


def farba(img, b, grupy, hx):
    P = POZA['%s_%d' % b['klatka']]
    c, part, ry = b['c'], b['part'], b['r'][..., 1]

    def pasma(m, v, barwy, progi):
        """Płaskie pasma: wartość v powyżej kolejnych progów daje kolejną barwę."""
        img[m] = np.stack([hx(x) for x in barwy])[np.searchsorted(progi, v[m])]

    # bębny: jaśniejszy środek linii, przegrody, symbole; bieg = kilka szerokich smug
    m = grupy['bebny']
    if m.any():
        ciem = np.clip(P['glow'], .45, 1)
        s, q, y = c[..., 2], c[..., 3], np.abs(ry - 5.75)
        pasma(m, -y, RED, [-1.02, -.62])
        n = np.round(s)
        f = s - n
        run = c[..., 0] > .3
        img[m & ~run & (np.abs(f) > .465)] = hx(SEP)
        w = WZ[(n % 3).astype(int), np.clip((24 - f * 48) * 16, 0, 767).astype(int), np.clip((q * 34 + 20) * 16, 0, 639).astype(int)]
        for k, t in enumerate(((EDGE, SEVEN, SEVEN), (BAR, BAR, BAR2), (COIN2, COIN, COIN2))):
            for v in (1, 2, 3):
                img[m & ~run & (n % 3 == k) & (w == v)] = hx(t[v - 1])
        img[m & run & (np.abs(np.abs(q) - .17) < .055)] = hx(EDGE)
        img[m & run & (np.abs(np.abs(q) - .36) < .07)] = hx(SEP)
        img[m] *= .35 + .65 * ciem
    # wypłata: żar i kamień w nodze
    m = grupy['zar']
    if m.any():
        e = P['ember']
        d = np.hypot(c[..., 2] / .95, (c[..., 3] + .25) / .62)
        pasma(m, np.where(part == 92, .75, 1.25 - d) * (.25 + .75 * e), EMBER, [.36, .62, .98])
    # monety: ciemniejszy środek krążka
    m = grupy['monety']
    for k in np.unique(part[m]):
        j = m & (part == k)
        d = np.hypot(c[..., 2], c[..., 3])
        img[j & (d < d[j].max() * .60)] *= .74
    # trzy lampy-oczy
    for k, on in enumerate(P['eyes']):
        m = part == 160 + k
        if m.any():
            pasma(m, 1 - np.hypot(c[..., 2] / .17, c[..., 3] / .40), EYE, [.28, .62])
            img[m] = img[m] * on + hx('#16261c') * (1 - on)
    # lampki w belkach: ten sam bieg co w figure.js
    L = P['lamp']
    for i in range(18):
        m = part == 61 + i
        if m.any():
            on = max(L[2], L[0]) * (1 if L[2] or abs((((i % 9 + i // 9) / 3 + L[1]) % 1) * 3) < .99 else .15)
            img[m] = hx(LAMP[int(on > .3)])
    # rondo podświetlone od dołu
    m = (part == 163) & (c[..., 3] > .80)
    on = max(P['eyes'])
    if m.any() and on > .3:
        d = np.abs(c[..., 0] - .25)
        img[m & (d < .125)] = hx(LIP[0])
        img[m & (d < .07)] = hx(LIP[1])
    return img
