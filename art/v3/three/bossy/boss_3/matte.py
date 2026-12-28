#!/usr/bin/env python3
"""Boss 3, krok 1: z ilustracji autora wycina postac i maluje tekstury dla scene.js.

python3 matte.py ILUSTRACJA KATALOG  ->  body.png (postac bez wskazowek i wahadla), pend.png, relief.png
Obrys: reczny wielokat (uklad: ilustracja * 1.5, poczatek w 330,90), dociagniety do ciemnych plam obrazu (GrabCut).
"""
import sys

import cv2
import numpy as np

S = 1.5
X0, Y0, W, H = 330, 60, 1060, 860  # wycinek ilustracji
OY = (90 - Y0) * S
BODY = [
    (918, 85), (946, 110), (954, 150), (948, 200), (946, 250), (962, 285), (1010, 300), (1050, 335), (1075, 385),
    (1085, 440), (1100, 500), (1112, 560), (1125, 605), (1165, 630), (1210, 665), (1270, 700), (1330, 735),
    (1400, 748), (1470, 765), (1515, 795), (1537, 870), (1520, 868), (1500, 825), (1488, 850), (1495, 900),
    (1480, 958), (1470, 950), (1472, 900), (1450, 845), (1425, 830), (1412, 860), (1398, 855), (1395, 830),
    (1350, 820), (1325, 840), (1318, 900), (1330, 930), (1355, 1000), (1372, 1060), (1340, 1045), (1300, 1010),
    (1275, 960), (1240, 925), (1215, 950), (1190, 925), (1165, 935), (1140, 890), (1115, 850), (1105, 880),
    (1135, 950), (1165, 1010), (1200, 1060), (1238, 1130), (1215, 1138), (1180, 1095), (1160, 1110), (1172, 1165), (1150, 1182), (1118, 1130), (1090, 1140),
    (1078, 1200), (1050, 1190), (1030, 1150), (985, 1160), (960, 1195), (900, 1200), (868, 1165), (835, 1150),
    (822, 1198), (790, 1205), (762, 1140), (735, 1130), (700, 1178), (668, 1190), (672, 1130), (640, 1105),
    (600, 1135), (560, 1165), (545, 1155), (570, 1100), (530, 1110), (478, 1132), (510, 1065), (580, 1000),
    (640, 940), (690, 880), (700, 800), (690, 730), (700, 640), (694, 615), (670, 640), (640, 700), (600, 750),
    (560, 780), (530, 800), (510, 860), (480, 900), (462, 965), (442, 970), (452, 900), (420, 890), (405, 850),
    (398, 820), (365, 870), (340, 920), (300, 985), (285, 1028), (268, 1025), (285, 965), (325, 910), (345, 860),
    (290, 890), (230, 910), (185, 935), (150, 985), (150, 950), (185, 895), (240, 850), (290, 815), (300, 780),
    (270, 740), (268, 690), (262, 660), (242, 690), (243, 730), (228, 778), (212, 765), (212, 720), (205, 680),
    (180, 690), (155, 695), (152, 730), (182, 790), (160, 790), (135, 755), (125, 705), (105, 720), (95, 760),
    (108, 815), (88, 800), (76, 750), (85, 705), (62, 720), (47, 752), (42, 720), (60, 680), (105, 645),
    (160, 620), (220, 590), (280, 560), (330, 515), (290, 520), (310, 492), (360, 480), (420, 492), (470, 465),
    (478, 430), (450, 390), (440, 340), (455, 320), (490, 345), (560, 365), (590, 340), (620, 300), (655, 255),
    (700, 240), (760, 230), (800, 190), (840, 130), (880, 95),
]
HOLES = [
    [(690, 620), (640, 700), (560, 780), (540, 740), (575, 690), (560, 640), (600, 560), (585, 545), (640, 600)],
    [(1108, 730), (1130, 735), (1140, 800), (1120, 850), (1100, 800)],
]
CLOCK = (912, 445)  # os wskazowek
PIVOT = (912, 590)  # os wahadla
HANDS = [((915, 335), (917, 435)), ((808, 435), (915, 402)), ((917, 435), (1022, 495))]


def pts(p):
    return (np.array(p, np.float32) + [0, OY]).round().astype(np.int32)


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(h, w, cell, seed):
    r = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    for o in range(4):
        c = max(2, cell >> o)
        n = r.random((h // c + 3, w // c + 3)).astype(np.float32)
        out += cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC) / 2**o
    return (out - out.mean()) / out.std()


def main(src, out):
    im = cv2.imread(src)[Y0:Y0 + H, X0:X0 + W]
    im = cv2.resize(im, None, fx=S, fy=S, interpolation=cv2.INTER_CUBIC)
    h, w = im.shape[:2]
    poly = np.zeros((h, w), np.uint8)
    cv2.fillPoly(poly, [pts(BODY)], 255)
    holes = np.zeros((h, w), np.uint8)
    for p in HOLES:
        cv2.fillPoly(holes, [pts(p)], 255)
    poly[holes > 0] = 0
    # dociagniecie obrysu: w pasie +-14 px decyduje ciemnosc wzgledem otoczenia
    lum = cv2.GaussianBlur(im, (0, 0), 1.6).astype(np.float32).mean(2)
    d_in = cv2.distanceTransform(poly, cv2.DIST_L2, 5)
    d_out = cv2.distanceTransform(255 - poly, cv2.DIST_L2, 5)
    sd = d_in - d_out
    local = cv2.GaussianBlur(lum, (0, 0), 30)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    trust = 1 - smooth(yy, 900 + OY, 1000 + OY)  # rabek w skalach: tylko wielokat i szum
    dark = (local - lum) / 5.0
    field = sd + np.clip(dark, -1, 1) * 12 * trust + noise(h, w, 34, 3) * 1.2 + noise(h, w, 46, 5) * 9 * (1 - trust)
    a = smooth(field, -2.2, 2.6)
    n, lab, st, _ = cv2.connectedComponentsWithStats((a > 0.4).astype(np.uint8))
    big = lab == 1 + st[1:, 4].argmax()
    a *= cv2.GaussianBlur(cv2.dilate(big.astype(np.float32), np.ones((5, 5))), (0, 0), 1)

    # wahadlo osobno, pod nim swiecaca wneka
    f = im.astype(np.float32) / 255
    cx, cy = PIVOT[0], PIVOT[1] + OY
    bob = (904, 818 + OY)
    pend = np.zeros((h, w), np.uint8)
    cv2.circle(pend, (bob[0], int(bob[1])), 90, 255, -1)
    cv2.rectangle(pend, (885, int(690 + OY)), (936, int(740 + OY)), 255, -1)
    cv2.rectangle(pend, (893, int(622 + OY)), (929, int(700 + OY)), 255, -1)
    pend_a = cv2.GaussianBlur(pend.astype(np.float32) / 255, (0, 0), 1.6)
    fix = cv2.dilate(pend, np.ones((25, 25)))
    for p, q in HANDS:
        cv2.line(fix, pts([p])[0].tolist(), pts([q])[0].tolist(), 255, 30)
    small = cv2.resize(im, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA)
    hole = cv2.resize(fix, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_NEAREST)
    fill = cv2.resize(cv2.inpaint(small, hole, 9, cv2.INPAINT_TELEA), (w, h), interpolation=cv2.INTER_CUBIC)
    m = cv2.GaussianBlur(fix.astype(np.float32) / 255, (0, 0), 3)[..., None]
    body = f * (1 - m) + fill.astype(np.float32) / 255 * m
    # wneka: blekitna poswiata miedzy zebrami skrzyni zegara
    r2 = ((xx - 912) / 92) ** 2 + ((yy - (765 + OY)) / 185) ** 2
    niche = np.exp(-r2 * 1.5) * (yy > cy - 20) * (0.86 + 0.14 * np.sin(xx / 13.0)) * (1 + 0.1 * noise(h, w, 26, 9))
    body = body * (1 - 0.55 * niche[..., None]) + np.array([0.80, 0.50, 0.30]) * niche[..., None] * 0.4

    # jasnosc do sali: podbicie jak na planszy, chlodne swiatlo na krawedziach od gory
    def grade(c):
        c = np.clip(c * 2.5 - 0.2, 0.02, None)
        c = c / (1 + 0.18 * c)
        l = c.mean(2, keepdims=True)
        c = l + (c - l) * 1.1
        return c + (c - cv2.GaussianBlur(c, (0, 0), 14)) * 0.55  # wyrazniejsze plamy

    body, pc = grade(body), grade(f)
    # rozowa luna tla przechodzila na strzepy
    hot = smooth(body[..., 2] / np.maximum(body[..., 0], 0.05), 0.66, 0.8)[..., None]
    hot = np.maximum(hot, ((1 - smooth(xx, 330, 400)) * smooth(yy, 900, 980))[..., None])
    body = body * (1 - hot) + np.minimum(body.mean(2, keepdims=True), 0.34) * np.array([1.36, 0.86, 0.84]) * hot
    low = smooth(yy, 880 + OY, 1160 + OY)[..., None]
    body = body * (1 - 0.18 * low)
    blur = cv2.GaussianBlur(a, (0, 0), 9)
    gy = cv2.Sobel(blur, cv2.CV_32F, 0, 1) * 9
    gx = cv2.Sobel(blur, cv2.CV_32F, 1, 0) * 9
    top = np.clip(gy * 0.9 + np.abs(gx) * 0.45, 0, 1) * smooth(a, 0.2, 0.9)
    top = np.clip(top * (0.62 + 0.6 * noise(h, w, 90, 11)), 0, 1)[..., None]
    body = body + (np.array([1.0, 0.66, 0.44]) - body) * top * 0.36
    # kolor poza obrysem: przedluzenie, zeby brzeg nie lapal tla
    k = (a > 0.6).astype(np.float32)
    num, den = cv2.GaussianBlur(body * k[..., None], (0, 0), 5), cv2.GaussianBlur(k, (0, 0), 5)[..., None]
    ext = num / np.maximum(den, 1e-3)
    e = smooth(a, 0.3, 0.8)[..., None]
    body = np.where(den > 1e-3, body * e + ext * (1 - e), body)

    def save(name, c, al):
        cv2.imwrite(f"{out}/{name}.png", (np.clip(np.dstack([c, al]), 0, 1) * 255).round().astype(np.uint8))

    save("body", body, a)
    save("pend", pc, pend_a)
    fat = np.sqrt(np.clip(cv2.distanceTransform((a > 0.5).astype(np.uint8), cv2.DIST_L2, 5) / 170, 0, 1))
    cv2.imwrite(f"{out}/relief.png", (cv2.GaussianBlur(fat, (0, 0), 14) * 255).astype(np.uint8))
    bg = np.full((h, w, 3), (0.20, 0.17, 0.15), np.float32)
    v = bg * (1 - a[..., None]) + body * a[..., None]
    cv2.imwrite(f"{out}/_podglad.png", (np.clip(v, 0, 1) * 255).astype(np.uint8))


if __name__ == "__main__":
    main(*sys.argv[1:3])
