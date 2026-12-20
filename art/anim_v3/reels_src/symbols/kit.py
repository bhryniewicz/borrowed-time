"""Mini-zestaw do rysowania symboli pixel-art: maski w nadpróbkowaniu, cieniowanie rampą, obrys."""
import math, numpy as np, cv2
from PIL import Image, ImageDraw

SS = 8          # nadpróbkowanie masek
PX = 3          # 1 piksel logiczny = 3 px źródła panelu
VOID = (0x1b, 0x1a, 0x1d)

def hexc(h): h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
def ramp(*hs): return [hexc(h) for h in hs]

class Sym:
    def __init__(s, lw, lh, seed=1):
        s.lw, s.lh = lw, lh
        s.rgb = np.zeros((lh, lw, 3), np.uint8)
        s.a = np.zeros((lh, lw), bool)
        s.rs = np.random.RandomState(seed)
        s.idx = np.zeros((lh, lw), int)
        s.rid = -np.ones((lh, lw), int)
        s.ramps = []
    # ---------- maski hi-res ----------
    def _new(s): return Image.new('L', (s.lw * SS, s.lh * SS), 0)
    def _np(s, im): return (np.asarray(im) > 127)
    def ellipse(s, cx, cy, rx, ry=None):
        ry = rx if ry is None else ry
        im = s._new(); ImageDraw.Draw(im).ellipse([(cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS], fill=255)
        return s._np(im)
    def poly(s, pts):
        im = s._new(); ImageDraw.Draw(im).polygon([(x * SS, y * SS) for x, y in pts], fill=255)
        return s._np(im)
    def rect(s, x0, y0, x1, y1): return s.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
    def chain(s, pts):
        """Suma kół wzdłuż kręgosłupa [(x,y,r),...] z interpolacją – kapsuły, ogony, płomienie."""
        im = s._new(); d = ImageDraw.Draw(im)
        for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * SS) + 2
            for i in range(n + 1):
                t = i / n; x = x0 + (x1 - x0) * t; y = y0 + (y1 - y0) * t; r = r0 + (r1 - r0) * t
                d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=255)
        return s._np(im)
    def rot(s, m, deg, cx, cy):
        M = cv2.getRotationMatrix2D((cx * SS, cy * SS), deg, 1.0)
        return cv2.warpAffine(m.astype(np.uint8) * 255, M, (s.lw * SS, s.lh * SS), flags=cv2.INTER_LINEAR) > 127
    def low(s, m):
        return m.reshape(s.lh, SS, s.lw, SS).mean((1, 3)) > 0.5
    # ---------- malowanie ----------
    def light(s, m, R=4.0, bulge=1.0, l=(-0.52, -0.64, 0.56), noise=0.0, nscale=5.0):
        d = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5) / SS
        h = np.clip(d / R, 0, 1)
        hp = R * np.sqrt(np.clip(1 - (1 - h) ** 2, 0, 1)) * bulge
        hp = cv2.GaussianBlur(hp, (0, 0), SS * 0.6)
        gy, gx = np.gradient(hp); gx *= SS; gy *= SS
        nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
        ln = math.sqrt(sum(v * v for v in l))
        L = (-gx * l[0] - gy * l[1] + l[2]) * nz / ln
        L = L.reshape(s.lh, SS, s.lw, SS).mean((1, 3))
        if noise:
            n = s.rs.rand(int(s.lh / nscale) + 2, int(s.lw / nscale) + 2).astype(np.float32)
            n = cv2.resize(n, (s.lw, s.lh), interpolation=cv2.INTER_CUBIC)
            L = L + (n - 0.5) * 2 * noise
        return L
    def part(s, m, rp, R=4.0, bulge=1.0, noise=0.0, th=None, seam=None, bias=0.0, nscale=5.0, l=(-0.52, -0.64, 0.56)):
        lm = s.low(m)
        L = s.light(m, R, bulge, l, noise, nscale) + bias
        n = len(rp)
        if th is None:
            th = {3: [0.25, 0.70], 4: [0.12, 0.45, 0.78], 5: [0.05, 0.34, 0.63, 0.86], 6: [0.0, 0.25, 0.48, 0.66, 0.86]}[n]
        idx = np.zeros(L.shape, int)
        for t in th: idx += (L > t)
        if seam is not None:
            dil = cv2.dilate(lm.astype(np.uint8), np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > 0
            ring = dil & ~lm & s.a
            s.rgb[ring] = seam
        cols = np.array(rp, np.uint8)
        s.rgb[lm] = cols[idx[lm]]
        s.a |= lm
        if rp not in s.ramps: s.ramps.append(rp)
        s.rid[lm] = s.ramps.index(rp); s.idx[lm] = idx[lm]
        return lm
    def shift(s, m, d, only=None):
        """Przesuwa ton rampy o d w obrębie maski (ręczne cienie/światła). only = rampa, której dotyczy."""
        lm = s.low(m) if m.shape[0] != s.lh else m
        for ri, rp in enumerate(s.ramps):
            if only is not None and rp is not only: continue
            sel = lm & s.a & (s.rid == ri)
            if not sel.any(): continue
            s.idx[sel] = np.clip(s.idx[sel] + d, 0, len(rp) - 1)
            s.rgb[sel] = np.array(rp, np.uint8)[s.idx[sel]]
    def lmask(s, pts):
        m = np.zeros((s.lh, s.lw), bool)
        for x, y in pts:
            if 0 <= x < s.lw and 0 <= y < s.lh: m[y, x] = True
        return m
    def fill(s, m, col):
        lm = s.low(m) if m.shape[0] != s.lh else m
        s.rgb[lm] = col; s.a |= lm; s.rid[lm] = -1; return lm
    def px(s, pts, col):
        for x, y in pts:
            if 0 <= x < s.lw and 0 <= y < s.lh: s.rgb[y, x] = col; s.a[y, x] = True; s.rid[y, x] = -1
    def erase(s, m):
        lm = s.low(m) if m.shape[0] != s.lh else m
        s.a[lm] = False
    def line(s, x0, y0, x1, y1, col):
        n = max(abs(x1 - x0), abs(y1 - y0))
        s.px([(round(x0 + (x1 - x0) * i / max(n, 1)), round(y0 + (y1 - y0) * i / max(n, 1))) for i in range(n + 1)], col)
    # ---------- wynik ----------
    def finish(s, shadow=True, outline8=False):
        a = s.a.astype(np.uint8)
        k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
        k = np.ones((3, 3), np.uint8) if outline8 else k4
        pad = 2
        A = np.pad(a, pad); RGB = np.pad(s.rgb, ((pad, pad), (pad, pad), (0, 0)))
        out = cv2.dilate(A, k) > 0
        res = np.zeros(A.shape + (4,), np.uint8)
        if shadow:
            sh = np.roll(np.roll(out, 1, 0), 1, 1)
            res[sh] = (0x0d, 0x0c, 0x0f, 110)
        res[out] = VOID + (255,)
        res[A > 0, :3] = RGB[A > 0]; res[A > 0, 3] = 255
        ys, xs = np.where(res[..., 3] > 0)
        res = res[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        im = Image.fromarray(res, 'RGBA')
        return im, im.resize((im.width * PX, im.height * PX), Image.NEAREST)
