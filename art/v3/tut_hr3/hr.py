# Pani z Kadr w samouczku, malowana plamami (29.12.2026): wzór = ekran bohatera (char_screen_condemned) i scenki bossów –
# miękka zakapturzona sylwetka w liliowej poświacie, postrzępione krawędzie pędzla, czerwone świece, zero konturu.
# Podmalówka z rozmytych plam, na niej trzy warstwy pociągnięć pędzla prowadzonych wzdłuż kształtu.
#   python3 art/v3/tut_hr3/hr.py <katalog>   → tut_hr_call.png (1240×930 ×4), tut_hr_cam.png (420×420 ×4)
import sys

import cv2
import numpy as np

W, H = 1240, 930
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
CAM = (240, 20, 780)  # kadr kamerki: x, y, bok


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def blur(a, s):
    return cv2.GaussianBlur(np.asarray(a, np.float32), (0, 0), s) if s > 0 else a


def noise(seed, s):
    k = max(1, int(s / 6))
    a = np.random.default_rng(seed).standard_normal((H // k + 2, W // k + 2)).astype(np.float32)
    a = cv2.resize(blur(a, s / k), (W, H), interpolation=cv2.INTER_CUBIC)
    return a / a.std()


def fog(seed):
    return sum(noise(seed + i, s) * k for i, (s, k) in enumerate(((150, 1.0), (70, .6), (30, .35), (12, .15)))) / 1.25


def spline(p, n=20):
    p = np.array(p, float)
    q = np.vstack([p[-1], p, p[0], p[1]])
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    return np.vstack([.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
                      for a, b, c, d in zip(q, q[1:], q[2:], q[3:])])


class Paint:
    def __init__(self):
        self.c = np.zeros((H, W, 3), np.float32)
        self.dx = noise(71, 7) * 2.4 + noise(72, 34) * 5
        self.dy = noise(73, 7) * 2.4 + noise(74, 34) * 5

    def shape(self, pts, soft, rag=1.0):
        m = np.zeros((H, W), np.uint8)
        cv2.fillPoly(m, [np.round(spline(pts) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        m = cv2.remap(m.astype(np.float32) / 255, X + self.dx * rag, Y + self.dy * rag, cv2.INTER_LINEAR)
        return blur(m, soft)

    def stroke(self, pts, w, soft, rag=1.0):
        """Fałda: gruba kreska, cieńsza na końcach."""
        p = np.array(pts, float)
        q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
        t = np.linspace(0, 1, 24, endpoint=False)[:, None]
        s = np.vstack([.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2
                             + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(q, q[1:], q[2:], q[3:])])
        m = np.zeros((H, W), np.uint8)
        for i, a in enumerate(s):
            r = w * (.25 + .75 * np.sin(np.pi * i / len(s)))
            cv2.circle(m, tuple(np.int32(a * 16)), int(r * 16), 255, -1, cv2.LINE_AA, 4)
        m = cv2.remap(m.astype(np.float32) / 255, X + self.dx * rag, Y + self.dy * rag, cv2.INTER_LINEAR)
        return blur(m, soft)

    def put(self, m, col, op=1.0):
        m = np.clip(m * op, 0, 1)[..., None]
        self.c = self.c * (1 - m) + np.asarray(col, np.float32) * m

    def glow(self, x, y, rx, ry, col, k):
        g = np.exp(-((X - x) / rx) ** 2 - ((Y - y) / ry) ** 2) * k
        self.c += g[..., None] * np.asarray(col, np.float32)


VOID, DARK, CLOTH, LILAC = rgb("#15121b"), rgb("#1d1826"), rgb("#332b40"), rgb("#574468")


def room(p):
    """Biuro kadr: tylko ciemne bryły w mgle, dwa ostrołuki i świece."""
    f = fog(5)
    p.c[:] = rgb("#241d30")
    p.c *= np.clip(1 + f * .14, .62, 1.5)[..., None]
    for x, w, t in ((40, 190, 130), (1010, 210, 90)):  # wnęki
        p.put(p.shape([(x, 760), (x, t + 170), (x + w * .5, t), (x + w, t + 170), (x + w, 760)], 9), VOID, .8)
        p.put(p.stroke([(x - 14, 700), (x - 10, t + 160), (x + w * .5, t - 22), (x + w + 10, t + 160), (x + w + 14, 700)],
                       10, 7), rgb("#4b3d5c"), .5)
    for x, w, t in ((250, 80, 420), (925, 70, 380), (1180, 90, 330)):  # szafy z aktami
        p.put(p.shape([(x, 930), (x, t), (x + w, t - 8), (x + w, 930)], 8), VOID, .7)
    p.glow(640, 330, 330, 360, LILAC, .75)
    p.glow(700, 640, 520, 260, LILAC, .35)
    p.c *= np.clip(1 + f * .11 + fog(15) * .09, .6, 1.4)[..., None]
    for x, y, s in ((118, 600, 1.2), (176, 640, .7), (1100, 560, 1.0), (1150, 610, .8), (285, 392, .7)):  # świece
        p.glow(x, y, 62 * s, 78 * s, rgb("#a01020"), .36)
        p.put(p.shape([(x - 17 * s, y + 16 * s), (x - 11 * s, y - 14 * s), (x, y - 58 * s), (x + 10 * s, y - 16 * s),
                       (x + 17 * s, y + 16 * s)], 5, .5), rgb("#cf1524"), .95)
        p.glow(x, y + 2 * s, 9 * s, 15 * s, rgb("#ff7a50"), .75)


def woman(p, tilt=0.0, dy=0.0, lift=0.0):
    """`tilt` – przechył kaptura (°), `dy` – oddech, `lift` – uniesiona teczka."""
    a = np.radians(tilt)

    def head(q):
        out = []
        for x, y in q:
            u, v = x - 630, y - 440
            out.append((630 + u * np.cos(a) - v * np.sin(a), 440 + u * np.sin(a) + v * np.cos(a) + dy))
        return out

    def body(q):
        return [(x, y + dy * .4) for x, y in q]

    cloak = body([(610, 400), (700, 410), (800, 470), (890, 560), (950, 720), (985, 960), (270, 960), (300, 740),
                  (350, 590), (440, 480), (530, 420)])
    p.put(p.shape(cloak, 30, 0), LILAC * 1.15, .55)
    m = p.shape(cloak, 5, 1.5)
    p.put(m, DARK)
    for q, w, k in (([(780, 500), (850, 640), (880, 900)], 34, .8), ([(690, 600), (740, 720), (750, 920)], 26, .55),
                    ([(440, 540), (390, 680), (370, 900)], 32, .6), ([(560, 620), (520, 740), (520, 920)], 22, .4)):
        p.put(p.stroke(body(q), w, 11) * m, CLOTH, k)
    for q, w in (([(820, 560), (815, 700), (830, 930)], 16), ([(640, 610), (640, 740), (630, 930)], 18),
                 ([(480, 560), (450, 700), (455, 930)], 16)):
        p.put(p.stroke(body(q), w, 8) * m, VOID, .85)
    # chusta na ramionach – dwa zawoje
    s = p.shape(body([(470, 455), (600, 520), (760, 445), (850, 520), (800, 590), (640, 640), (480, 610), (400, 545)]),
                6, 1.3)
    p.put(s, rgb("#2a2335"))
    p.put(p.stroke(body([(820, 510), (700, 570), (560, 585), (430, 530)]), 20, 8) * s, rgb("#463a56"), .85)
    p.put(p.stroke(body([(800, 565), (680, 615), (560, 625), (470, 595)]), 13, 7) * s, VOID, .8)
    # kaptur: wysoki, węższy niż u klas, lekko w bok
    hood = head([(676, 92), (748, 128), (806, 214), (836, 330), (846, 430), (800, 520), (650, 556), (520, 510), (470, 428),
                 (480, 310), (524, 196), (594, 116)])
    p.put(p.shape(hood, 34, 0), LILAC * 1.3, .5)
    h = p.shape(hood, 5, 1.4)
    p.put(h, rgb("#2b2437"))
    p.put(p.stroke(head([(672, 116), (752, 196), (796, 320), (800, 480)]), 38, 14) * h, rgb("#4c3e5b"), .9)
    p.put(p.stroke(head([(690, 168), (742, 290), (746, 450)]), 14, 8) * h, DARK, .75)
    p.put(p.stroke(head([(610, 132), (520, 226), (488, 350)]), 13, 8) * h, rgb("#3e3349"), .7)
    face = p.shape(head([(584, 190), (654, 236), (694, 330), (690, 430), (630, 506), (548, 470), (500, 384), (512, 270)]),
                   8, 1.1)
    p.put(face, rgb("#0b090e"))
    p.put(p.stroke(head([(618, 200), (692, 276), (712, 390), (680, 480)]), 8, 6) * h, rgb("#5d4d6d"), .6)
    # rękawy złożone na teczce; teczka i kartka to plamy
    y = -lift
    f = p.shape([(500, 742 + y), (712, 700 + y), (752, 930 + y), (536, 960 + y)], 4, .5)
    k = p.shape([(512, 716 + y), (716, 674 + y), (730, 750 + y), (524, 790 + y)], 4, .3)
    p.put(k, rgb("#8f7f84"), .85)
    p.put(f, rgb("#57141d"))
    p.put(p.stroke([(520, 762 + y), (610, 744 + y), (708, 724 + y)], 13, 8, .4) * f, rgb("#7d1b27"), .8)
    p.put(p.stroke([(600, 800 + y), (640, 792 + y), (684, 784 + y)], 9, 5, .4) * f, rgb("#8f7f84"), .55)
    for q in ([(948, 690), (880, 790), (730, 838), (640, 858), (560, 960), (980, 960)],
              [(292, 700), (390, 812), (510, 872), (612, 880), (600, 960), (270, 960)]):
        q = [(x, v + y * .6 + dy * .4) for x, v in q]
        c = p.shape(q, 6, 1.2)
        p.put(blur(c, 10), VOID, .55)
        p.put(c, rgb("#282130"))
        p.put(p.stroke([(a, b + 24) for a, b in q[:4]], 16, 9) * c, rgb("#41354e"), .85)


def brush(c):
    """Pociągnięcia: kolor z podmalówki, kierunek wzdłuż kształtu, coraz drobniejsze; bez konturu."""
    g = blur(c @ np.array([.3, .5, .2], np.float32), 5)
    gx, gy = blur(cv2.Sobel(g, cv2.CV_32F, 1, 0), 9), blur(cv2.Sobel(g, cv2.CV_32F, 0, 1), 9)
    ang = np.arctan2(gy, gx) + np.pi / 2
    mag = np.hypot(gx, gy)
    swirl = noise(90, 60) * .5
    img = np.clip(c * 255, 0, 255)
    out = blur(img, 6)
    r = np.random.default_rng(12)
    for size, n, op, near in ((26, 5200, .55, 0), (14, 15000, .5, 0), (7, 26000, .42, .0035)):
        lay = np.uint8(np.clip(out, 0, 255)).copy()
        ys, xs = r.integers(0, H, n), r.integers(0, W, n)
        ln, wd, sh = r.uniform(1.3, 2.6, n), r.uniform(.45, .8, n), r.normal(1, .055, n)
        turn = r.normal(0, .28, n)
        for i in range(n):
            y, x = ys[i], xs[i]
            if near and mag[y, x] < near:
                continue
            a = ang[y, x] + turn[i] if mag[y, x] > .0012 else .5 + swirl[y, x] + turn[i]
            col = np.clip(img[y, x] * sh[i], 0, 255)
            cv2.ellipse(lay, (int(x) * 16, int(y) * 16), (int(size * ln[i] * 8), int(size * wd[i] * 8)),
                        float(np.degrees(a)), 0, 360, tuple(float(v) for v in col), -1, cv2.LINE_AA, 4)
        out = out * (1 - op) + blur(lay.astype(np.float32), 1.1) * op
    return blur(out / 255, .8)


def frame(**pose):
    p = Paint()
    room(p)
    woman(p, **pose)
    low = np.clip((Y - 760 + fog(33) * 50) / 260, 0, 1) * .38  # mgła u dołu
    p.put(low, rgb("#3a2e48"))
    d = np.hypot((X - 640) / 820, (Y - 440) / 640)
    p.c = np.clip(p.c * (1 - .5 * np.clip(d, 0, 1.2) ** 2)[..., None], 0, 1)
    c = brush(p.c)
    return np.clip(c * (1 + noise(91, 1.2) * .012)[..., None], 0, 1)


POSES = ({}, {"tilt": 1.6, "dy": -3, "lift": 3}, {"tilt": -1.8, "dy": 2, "lift": 0}, {"tilt": 3.0, "dy": -5, "lift": 8})

if __name__ == "__main__":
    out = sys.argv[1]
    fs = [frame(**q) for q in POSES[:int(sys.argv[2]) if len(sys.argv) > 2 else 4]]
    x, y, s = CAM
    cam = [cv2.resize(np.clip(f[y:y + s, x:x + s] * 1.25, 0, 1), (420, 420), interpolation=cv2.INTER_AREA) for f in fs]
    for name, a in (("tut_hr_call", fs), ("tut_hr_cam", cam)):
        cv2.imwrite(f"{out}/{name}.png", np.uint8(np.hstack(a)[..., ::-1] * 255 + .5))
