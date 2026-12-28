# Boss 7 – krok 3: malowanie klatek z three.js (mgła i dym w plamach, pędzel Kuwahara, miękkie krawędzie), taśmy PNG.
# python3 paint.py <katalog roboczy> <katalog taśm albo -> [stan ...]
import glob, json, os, sys
import cv2
import numpy as np

cv2.setNumThreads(2)

RAW, OUT = sys.argv[1], sys.argv[2]
STATES = sys.argv[3:] or ["idle", "walk", "attack", "hit", "die"]
NAME = os.environ.get("BOSS", "boss_fig_triple_seven")
W, H, GY = 1480, 960, 890  # kadr sceny; posadzka w wierszu 890
K = 0.40  # px taśmy na px ilustracji
SS = 2  # malowanie w dwukrotności taśmy
rng = np.random.default_rng(70)
sw, sh = round(W * K * SS), round(H * K * SS)


def puff(n):  # plama dymu: strzępiasta kępa, twardsza niż gładki gradient
    y, x = np.mgrid[-1:1:96j, -1:1:96j]
    a = np.zeros((96, 96))
    for _ in range(6):
        cx, cy, r = rng.uniform(-.42, .42), rng.uniform(-.42, .42), rng.uniform(.25, .6)
        a = np.maximum(a, np.clip((r - np.hypot(x - cx, (y - cy) * 1.2)) * 4, 0, 1) * rng.uniform(.55, 1))
    return cv2.GaussianBlur(a.astype(np.float32), (0, 0), 1.6)


PUFF = [puff(i) for i in range(8)]


def stamp(dst, k, x, y, r, col, op, over):
    r = max(r, 2)
    x0, x1, y0, y1 = int(max(x - r, 0)), int(min(x + r, sw)), int(max(y - r, 0)), int(min(y + r, sh))
    if x1 <= x0 or y1 <= y0:
        return dst
    M = np.float32([[2 * r / 96, 0, x - r - x0], [0, 2 * r / 96, y - r - y0]])
    a = cv2.warpAffine(PUFF[k % 8], M, (x1 - x0, y1 - y0), flags=cv2.INTER_LINEAR)[..., None] * op
    src = np.concatenate([np.array(col[::-1], np.float32) / 255 * a, a], 2)
    d = dst[y0:y1, x0:x1]
    dst[y0:y1, x0:x1] = src + d * (1 - a) if over else d + src * (1 - d[..., 3:])
    return dst


def smoke(im, st, u, m):  # dym z kapelusza (w tył) i mgła u rąbka; pętla: faza kępki wraca do początku
    s = K * SS
    X, Y = (W / 2) * s, GY * s
    fade = 1 - m["dissolve"]
    lag = {"walk": 1.0, "idle": .35}.get(st, .5)
    cyc = {"walk": 1, "idle": 1}.get(st, 1)
    for i in range(9):
        t = (i / 9 + u * cyc) % 1
        x = m["hat"][0] - 14 - (18 + 120 * lag * t ** 1.2) + 12 * np.sin(6.283 * (t * 1.3) + i % 3) + 14
        y = m["hat"][1] - 26 + 88 * t * (1 if st != "die" else .6)
        col = [(40, 30, 44), (52, 38, 54), (34, 26, 38)][i % 3]
        im = stamp(im, i, X + x * s, Y - y * s, (24 + 52 * t) * s, col, .8 * np.sin(np.pi * min(t * 1.25 + .12, 1)) * fade, i % 2 == 0)
    for i in range(14):
        t = (i / 14 + u) % 1
        side = -1 if i % 2 else 1
        x = side * (120 + (i * 53 % 150)) + (-70 * t * lag + 18 * side * t)
        col = [(34, 25, 38), (48, 30, 44), (28, 22, 33), (62, 26, 38)][i % 4]
        im = stamp(im, i + 3, X + x * s, Y - (30 + (i * 17 % 40) + 20 * t) * s, (62 + 40 * t) * s, col, .7 * np.sin(np.pi * t) * fade, i % 3 == 0)
    if m["dissolve"] > 0:  # popiół unosi się z kopca
        d = m["dissolve"]
        for i in range(26):
            t = d * 1.25 - i / 26 * .3
            if t <= 0 or t >= 1.05:
                continue
            x = (i * 97 % 560) - 280 - 60 * t
            col = [(38, 28, 40), (58, 38, 52), (96, 30, 40), (30, 24, 34)][i % 4]
            im = stamp(im, i, X + x * s, Y - (20 + (i * 31 % 90) + 170 * t) * s, (60 * (1 - .5 * t)) * s, col, .75 * np.sin(np.pi * min(t, 1)), True)
    return im


def kuwahara(im, r):  # pędzel: z czterech ćwiartek bierze najspokojniejszą
    k = r + 1
    lum = im[..., :3].sum(2) / 3 + im[..., 3] * .5
    best, var = None, None
    for ay in (0, r):
        for ax in (0, r):
            o = dict(ksize=(k, k), anchor=(ax, ay), borderType=cv2.BORDER_REPLICATE)
            mu, l1, l2 = cv2.blur(im, **o), cv2.blur(lum, **o), cv2.blur(lum * lum, **o)
            v = l2 - l1 * l1
            if best is None:
                best, var = mu, v
            else:
                w = (v < var)
                best, var = np.where(w[..., None], mu, best), np.where(w, v, var)
    return best


def frame(st, i, n):
    f = f"{RAW}/f_{st}_{i:02d}"
    a = cv2.imread(f + ".png", -1).astype(np.float32) / 255
    a[..., 3] = (a[..., 3] > .5)
    a[..., :3] *= a[..., 3:]
    im = cv2.resize(a, (sw, sh), interpolation=cv2.INTER_AREA)
    im = smoke(im, st, i / n, json.load(open(f + ".json")))
    sharp = im
    im = kuwahara(kuwahara(im.astype(np.float32), 4), 3)
    # oczy, siódemki i żar zostają czytelne
    e = np.clip((sharp[..., :3].max(2) - .42) * 5, 0, 1)[..., None] * .7
    im = im * (1 - e) + sharp * e
    glow = np.clip(sharp[..., :3] - .5, 0, 1) * sharp[..., 3:]
    im[..., :3] += cv2.GaussianBlur(glow, (0, 0), 9) * .55 * im[..., 3:]
    im = cv2.resize(im, (sw // SS, sh // SS), interpolation=cv2.INTER_AREA)
    al = im[..., 3:]
    c = np.where(al > .003, im[..., :3] / np.maximum(al, .003), 0)
    return np.dstack([np.clip(c, 0, 1), np.clip(al, 0, 1)])


info = {}
for st in STATES:
    n = len(glob.glob(f"{RAW}/f_{st}_??.png"))
    fr = [frame(st, i, n) for i in range(n)]
    al = np.max([f[..., 3] for f in fr], 0) > .02
    xs, foot = np.where(al.any(0))[0], round(GY * K)
    half = int(max(sw // SS / 2 - xs[0], xs[-1] - sw // SS / 2)) + 10  # +10: miejsce na kontur shadera
    top = max(int(np.where(al.any(1))[0][0]) - 10, 0)
    half = min(half, sw // SS // 2)
    c = sw // SS // 2
    cut = [f[top:foot + 4, c - half:c + half] for f in fr]
    im = np.hstack(cut)
    rgb = im[..., :3]
    cv2.imwrite(f"{RAW if OUT == '-' else OUT}/{NAME}_{st}.png", (im * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    info[st] = {"frames": n, "size": [2 * half, foot + 4 - top], "anchor": [half, foot - top]}
    if st == "idle":
        b = np.where((cut[0][..., 3] > .5).any(1))[0]
        info[st]["h"] = int(foot - top - b[0])
p = f"{RAW}/tapes.json"
old = json.load(open(p)) if os.path.exists(p) else {}
old.update(info)
json.dump(old, open(p, "w"))
print(info)
