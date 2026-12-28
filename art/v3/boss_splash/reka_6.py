# Ilustracja 6. bossa: uniesiona ręka (ta sama poza co u bossa 5) zamieniona na wyciągniętą w bok, dłonią w dół.
# Malowane plamami wprost na obrazie autora: mgła w miejscu starej dłoni, potem nowe przedramię, dłoń i palce.
#   python3 art/v3/boss_splash/reka_6.py <boss_6.png> <wynik.png>
import sys

import cv2
import numpy as np

SS = 3
rng = np.random.default_rng(6)
src = cv2.imread(sys.argv[1]).astype(np.float32)
H, W = src.shape[:2]


def poly(pts, soft=0.0):
    m = np.zeros((H * SS, W * SS), np.uint8)
    cv2.fillPoly(m, [np.round(np.array(pts, np.float32) * SS).astype(np.int32)], 255, cv2.LINE_AA)
    m = cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    return cv2.GaussianBlur(m, (0, 0), soft) if soft else m


def spline(pts, n=40):
    p = np.array(pts, np.float32)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + [p[-2][None]])


# --- mgła zamiast starej dłoni i przedramienia
OLD = [(396, 190), (425, 130), (470, 105), (530, 108), (580, 140), (578, 190), (545, 262), (536, 280), (552, 318),
       (574, 326), (566, 345), (548, 362), (500, 400), (470, 440), (428, 440), (416, 330), (414, 262), (396, 240)]
gone = poly(OLD)
hard = (cv2.dilate((gone > 0.02).astype(np.uint8), np.ones((9, 9))) > 0)
# barwa: gładkie przejście między brzegami (równanie Laplace'a) liczone z rozmytego tła; ciemny rękaw nie wpływa
low = cv2.GaussianBlur(src, (0, 0), 5)
body = poly([(560, 335), (700, 300), (700, 700), (400, 700), (400, 441)]) > 0.5
known = ~hard & ~body
fill = low.copy()
fill[~known] = src[60:200, 560:620].reshape(-1, 3).mean(0)
y0, y1, x0, x1 = 60, 520, 350, 640
f, k = fill[y0:y1, x0:x1], known[y0:y1, x0:x1]
for i in range(6000):
    g = f.copy()
    g[1:-1, 1:-1] = (f[:-2, 1:-1] + f[2:, 1:-1] + f[1:-1, :-2] + f[1:-1, 2:]) / 4
    f = np.where(k[..., None], f, g)
fill[y0:y1, x0:x1] = f
# faktura: wyższe częstości z czystych miejsc tej samej mgły, kładzione nakładającymi się plamami
high = src - cv2.GaussianBlur(src, (0, 0), 14)
acc, wgt = np.zeros_like(src), np.zeros((H, W, 1), np.float32)
R = 26
yy, xx = np.mgrid[-R:R, -R:R]
win = np.clip(1.15 - np.hypot(yy, xx) / R, 0, 1)[..., None].astype(np.float32) ** 1.5
for cy in range(80, 480, 13):
    for cx in range(370, 620, 13):
        sx, sy = rng.integers(500, 610), rng.integers(30, 85)
        acc[cy - R:cy + R, cx - R:cx + R] += high[sy - R + 26:sy + R + 26, sx - R:sx + R] * win
        wgt[cy - R:cy + R, cx - R:cx + R] += win ** 2
tex = acc / np.sqrt(np.maximum(wgt, 1e-3))
fog = fill + tex
m = cv2.GaussianBlur(cv2.dilate(gone, np.ones((9, 9))), (0, 0), 3)[..., None]
out = src * (1 - m) + fog * m

# --- nowa ręka: sylwetka z plam o poszarpanym brzegu, jasność z odległości od górnej krawędzi
sil = np.zeros((H * SS, W * SS), np.uint8)
lum = np.zeros((H, W), np.float32)


def blob(c, r, squash=1.0, ang=0.0):
    n = 9
    a = np.sort(rng.uniform(0, 2 * np.pi, n))
    rr = r * rng.uniform(0.74, 1.2, n)
    p = np.stack([np.cos(a) * rr, np.sin(a) * rr * squash], 1)
    ca, sa = np.cos(ang), np.sin(ang)
    p = p @ np.array([[ca, sa], [-sa, ca]]) + np.array(c)
    cv2.fillPoly(sil, [np.round(p * SS).astype(np.int32)], 255, cv2.LINE_AA)
    return p


def limb(pts, radii, step=3.5, light=0.0):
    c = spline(pts)
    seg = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]
    for s in np.arange(0, seg[-1], step):
        t = s / seg[-1]
        x, y = np.interp(s, seg, c[:, 0]), np.interp(s, seg, c[:, 1])
        r = np.interp(t, np.linspace(0, 1, len(radii)), radii)
        blob((x, y), r)
        if light:  # grzbiet: jaśniejsza plama u góry kończyny
            q = np.array([[x - r * 0.8, y - r * 0.15], [x, y - r * 0.8], [x + r * 0.8, y - r * 0.25], [x, y + r * 0.1]])
            t2 = np.zeros((H, W), np.float32)
            cv2.fillPoly(t2, [np.round(q + rng.normal(0, 1.2, q.shape)).astype(np.int32)], 1.0)
            lum[t2 > 0] += light * rng.uniform(0.2, 1.0)


# ramię i przedramię: od barku pod kapturem przez łokieć do nadgarstka
limb([(590, 402), (532, 402), (474, 424), (428, 448), (388, 466)], [62, 56, 42, 28, 21], 6)
limb([(396, 460), (372, 474), (352, 486)], [21, 25, 19], 4, 0.7)  # dłoń


def finger(pts, r, light):
    """Człony z pogrubionymi stawami, na końcu pazur."""
    n = len(pts)
    for i in range(n - 1):
        k = r * (1 - 0.17 * i)
        end = 1.2 if i == n - 2 else k * 0.86
        limb([pts[i], pts[i + 1]], [k, k * 0.8, end], 3.5, light)
        if i:
            blob(pts[i], k * 1.22)


finger([(368, 462), (330, 442), (290, 452), (268, 486), (262, 522)], 12, 1.8)
finger([(356, 474), (320, 476), (294, 508), (290, 546), (300, 580)], 13, 1.8)
finger([(354, 488), (334, 518), (334, 556), (350, 594), (346, 622)], 13, 1.6)
finger([(372, 494), (374, 528), (392, 556), (394, 586)], 11.5, 1.2)
# strzępy rękawa pod przedramieniem
for x, y, ln, r in [(428, 462, 62, 10), (446, 460, 104, 11), (464, 455, 80, 15)]:
    limb([(x, y), (x + 4, y + ln * 0.5), (x - 2, y + ln)], [r, r * 0.8, 2], 4)

a = cv2.resize(sil, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
a = cv2.GaussianBlur(a, (0, 0), 0.7)
# barwa z ciemnego rękawa obok, z jego fakturą; światło grzbietu w barwie płótna postaci
sleeve = src[400:560, 500:600]
dark = np.median(sleeve.reshape(-1, 3), 0)
# płótno przedramienia: faktura z boku tułowia tego samego bossa, przesunięta pod nową rękę; palce gładkie i ciemne
arm = np.roll(src, (-215, -150), (0, 1))
ok = cv2.GaussianBlur(poly([(385, 440), (520, 340), (640, 340), (640, 540), (385, 500)]), (0, 0), 14)[..., None]
grit = np.roll(src, (-215, -190), (0, 1))
flat = dark + 3 + np.clip(grit - cv2.GaussianBlur(grit, (0, 0), 14), -6, 6) * 0.7
arm = (arm * 1.12) * ok + flat * (1 - ok)
glow = cv2.GaussianBlur(lum, (0, 0), 1.6)[..., None]
arm += glow * np.array([1.05, 0.72, 1.0], np.float32) * 1.5
# mgła przed dłonią: im dalej od tułowia, tym bliżej barwy powietrza (jak prawa ręka)
air = cv2.GaussianBlur(out, (0, 0), 20)
gx = np.clip((520 - np.arange(W)) / 260.0, 0, 1)[None, :, None] * 0.16
arm = arm * (1 - gx) + air * gx
# w rękawie nowa ręka wtapia się w stary materiał
keep = np.clip((np.arange(W) - 455) / 60.0, 0, 1)[None, :] * (cv2.GaussianBlur(src.mean(2), (0, 0), 3) < 46)
keep = keep * (cv2.dilate(m[..., 0], np.ones((21, 21))) < 0.02)
a = a * (1 - cv2.GaussianBlur(keep.astype(np.float32), (0, 0), 3))
out = out * (1 - a[..., None]) + arm * a[..., None]
# plamy pędzla w miejscu przeróbki, żeby brzegi miały ten sam rys co reszta
zone = cv2.GaussianBlur(np.clip(cv2.dilate(np.maximum(a, m[..., 0]), np.ones((7, 7))), 0, 1), (0, 0), 2)[..., None]
img = np.clip(out, 0, 255).astype(np.uint8)
dab = cv2.medianBlur(img, 5).astype(np.float32)
g = src[6:94, 470:610] - cv2.GaussianBlur(src, (0, 0), 1.6)[6:94, 470:610]
gt = np.vstack([np.hstack([g, g[:, ::-1]] * 7), np.hstack([g, g[:, ::-1]] * 7)[::-1]] * 6)[:H, :W]
out = out * (1 - zone) + (dab + gt) * zone
cv2.imwrite(sys.argv[2], np.clip(np.round(out), 0, 255).astype(np.uint8))
