"""Matowy malunek Inkasenta prądu (../MAT.md, krok 3): ektoplazma w czterech płaskich tonach, jej odblask na szacie i żelazie, jądro piorunów."""
import cv2
import numpy as np
from mat_look import ss, vn

EKTO = ['#15262a', '#20463c', '#3a6a50', '#7fb584']       # przygaszona zieleń; najjaśniejsza tylko w jądrze
PROGI = [.44, .74, .95]
ODBLASK = '#35594a'
PIORUN = ['#6f93ea', '#dfe9ff']


def farba(img, b, grupy, hx):
    K, blur = b['K'], lambda a, s: cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)
    m, glow = grupy['ekto'], b.get('glow', 1.)
    if m.any():
        w = m.astype(np.float32)
        bryla = blur(w, 5 * K)                                             # gdzie smug jest dużo, tam świeci
        lam = np.clip(b['n'] @ (np.float32([-.35, .72, .60]) / 1.0), 0, 1)
        lam = blur(lam * w, 1.6 * K) / np.maximum(blur(w, 1.6 * K), 1e-3)
        u, s = b['c'][..., 0], b['c'][..., 2]                              # u – wzdłuż smugi (ku końcowi ciemniej), s – droga
        fl = b.get('fl', 0.)
        f = lambda d: vn(b['c'][..., 3] * 3.2 + 5, s * .8 - d * 3, 11)
        smuga = f(fl % 1) * (1 - fl % 1) + f(fl % 1 - 1) * (fl % 1)
        x, y = b['r'][..., 0], b['r'][..., 1]                              # jasny strumień od gardła w dół (jak na ilustracji), gaśnie ku dołowi
        nurt = np.exp(-((x - 1.15 - .30 * np.clip(7.2 - y, 0, 6)) / .55) ** 2) * ss(2.2, 5.5, y) * (1 - ss(7.6, 8.6, y))
        v = .30 * nurt + .60 * lam + .42 * bryla - .22 * ss(.45, 1, u) + .42 * (smuga - .5) + .02 + (glow - 1) * .55
        v = blur(np.where(m, v, 0), 1.5 * K) / np.maximum(blur(w, 1.5 * K), 1e-3)
        c = np.repeat(hx(EKTO[0])[None], m.sum(), 0)
        for i, p in enumerate(PROGI):
            c += (hx(EKTO[i + 1]) - hx(EKTO[i])) * ss(p - .025, p + .025, v[m])[:, None]
        img[m] = c
        L = blur(w, 7 * K) * glow                                          # odblask: jeden płaski ton przy samej ektoplazmie
        for g in ('szata', 'tyl', 'zelazo', 'zelazo2'):
            k = grupy[g]
            a = (.50 * ss(.27, .31, L) * k)[..., None]
            img = img * (1 - a) + hx(ODBLASK) * a
    m = grupy['pustka']                                                    # zielony poblask oczu w kapturze: jeden płaski krąg
    if m.any() and grupy['oczy'].any():
        a = ss(.10, .13, blur(grupy['oczy'].astype(np.float32), 5 * K)) * m
        img = img * (1 - a[..., None]) + hx('#1d4a36') * a[..., None]
    m = grupy['piorun']
    if m.any():
        d = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5) / K
        img[m] = np.where((d[m] > .75)[:, None], hx(PIORUN[1]), hx(PIORUN[0]))
    return img.astype(np.float32)
