"""studio_c: malarska obróbka podmalówki (fasety pędzla, tusz, mgła), znak na murze, taśma, podgląd.
python3 paint.py RAW_DIR WORK_DIR"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter as gf, map_coordinates, zoom, binary_dilation
from scipy.spatial import cKDTree

RAW, WORK = Path(sys.argv[1]), Path(sys.argv[2])
HERE = Path(__file__).resolve().parent
REPO = HERE.parents[4]
OUT = REPO / "assets/sprites/v3/roj"
W, H = 1920, 1080
A = json.loads((HERE / "anim.json").read_text())
BX, BY, BW, BH = A["box"]
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)


def noise(seed, cell, oct_=4):
    r = np.random.default_rng(seed)
    out, amp, tot = np.zeros((H, W), np.float32), 1.0, 0.0
    for o in range(oct_):
        c = max(cell / 2**o, 2)
        g = r.random((int(H / c) + 4, int(W / c) + 4)).astype(np.float32)
        out += amp * map_coordinates(g, [YY / c + 1, XX / c + 1], order=1)
        tot += amp
        amp *= .55
    return out / tot


def cells(size, seed, warp, sx=1.0, sy=1.0):
    """Indeks najbliższego 'pociągnięcia' dla każdego piksela (stały w kadrze = brak migotania między klatkami)."""
    r = np.random.default_rng(seed)
    gx, gy = np.meshgrid(np.arange(-1, W / (size * sx) + 1), np.arange(-1, H / (size * sy) + 1))
    p = np.stack([gx.ravel(), gy.ravel()], 1) + r.random((gx.size, 2)) * .95
    qx = (XX + (noise(seed + 1, 14, 2) - .5) * warp) / (size * sx)
    qy = (YY + (noise(seed + 2, 14, 2) - .5) * warp) / (size * sy)
    _, i = cKDTree(p).query(np.stack([qx.ravel(), qy.ravel()], 1), workers=4)
    c = np.clip(p * [size * sx, size * sy], 0, [W - 1, H - 1]).astype(int)
    return i.reshape(H, W), c, (r.random(len(p)) - .5).astype(np.float32)


C_WALL, C_MID, C_FIG, C_DET = (cells(24, 3, 26, 1.5, .8), cells(13, 7, 16, 1.2, .9),
                               cells(8, 11, 6, .85, 1.3), cells(5, 19, 4))


def facet(img, c, blur=1.0, jit=.0):
    b = gf(img, (blur, blur, 0) if img.ndim == 3 else blur)
    i, pos, j = c
    out = b[pos[:, 1], pos[:, 0]]
    if jit:
        out = out * (1 + jit * j[:, None])
    return out[i]


FOG = gf(noise(41, 260, 5), 3)
GRIT = noise(43, 5, 2) - .5
VIG = np.clip(1.12 - .62 * (((XX - 1090) / 1180)**2 + ((YY - 500) / 760)**2), .16, 1)[..., None]


def halo(light):
    f = A["flame_px"]
    d = np.hypot(XX - f[0], YY - f[1])
    g = .24 * np.exp(-(d / 95)**1.3) + .11 * np.exp(-(d / 330)**1.2)
    return (g * light * (.72 + .56 * FOG))[..., None] * np.array([.50, .92, .58], np.float32)


def paint(img, mask, light, with_halo=1.0):
    """img 0..1 (pełny kadr), mask: G = postać, B = detal."""
    fig = facet(mask[..., 1:2], C_FIG, .5)
    det = facet(gf(mask[..., 2:3].astype(np.float32), (2.5, 2.5, 0)), C_DET, .3) > .18
    wall = .5 * gf(facet(img, C_WALL, 3.5, .22), (1.3, 1.3, 0)) + .5 * facet(img, C_MID, 2, .16)
    f = .86 * facet(img, C_FIG, 1.3, .20) + .14 * img
    d = .75 * facet(img, C_DET, .8, .10) + .25 * img
    # blada mgła za plecami postaci (jak na portretach autora) – sylwetka się odcina
    bd = np.exp(-(((XX - 350) / 330)**2 + ((YY - 430) / 420)**2))[..., None] * np.clip(FOG * 2.1 - .45, 0, 1)[..., None]
    wall = wall + bd * np.array([.150, .185, .185], np.float32) * (.75 + .55 * light)
    fa = gf(fig, (.7, .7, 0))
    out = wall * (1 - fa) + f * fa
    da = gf(det.astype(np.float32), (.7, .7, 0))
    out = out * (1 - da) + d * da
    # tusz na krawędzi sylwetki
    edge = np.clip(gf(fig, (3.5, 3.5, 0)) * (1 - gf(fig, (3.5, 3.5, 0))) * 4, 0, 1) * (1 - da)
    out = out * (1 - .45 * edge)
    return grade(out, light * with_halo)


def grade(c, light):
    c = np.clip(c, 0, 1)
    lum = c.mean(2, keepdims=True)
    c = lum + (c - lum) * 1.18
    c = np.clip(c, 0, 1)**1.32 * 1.05
    c = c * VIG * (1 + .35 * (FOG[..., None] - .5)) + GRIT[..., None] * .012
    fogc = np.array([.16, .15, .21], np.float32) * (1 - light) * .5 + np.array([.13, .20, .17], np.float32) * light
    c = c + fogc * np.clip(FOG[..., None] - .43, 0, 1) * 1.1 * np.clip(YY / H + .15, 0, 1)[..., None]
    c = c + halo(light)
    ink = np.array([.055, .051, .062], np.float32)          # czernie jak void-deep, nigdy czysta czerń
    return np.clip(ink + c * (1 - ink), 0, 1)


def load(n):
    return np.asarray(Image.open(RAW / f"{n}.png").convert("RGB"), np.float32) / 255


def full(n, base):
    b = base.copy()
    b[BY:BY + BH, BX:BX + BW] = load(n)
    return b


def im(a):
    return Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))


def candle_flames(c, k=1.0):
    for x, y, s in ((1700, 893, 1.0), (1740, 914, .85), (1780, 893, 1.1)):
        dx, dy = (XX - x) / (7 * s), (YY - y) / (17 * s)
        fl = np.clip(1.25 - np.hypot(dx * (1.25 - dy * .55), dy), 0, 1)[..., None]
        gl = np.exp(-np.hypot(XX - x, YY - y) / 60)[..., None] * .20
        c = c + gl * np.array([1, .10, .13]) * k
        c = c * (1 - fl) + fl * np.array([1, .22, .20]) * k + np.clip(fl - .7, 0, 1) * np.array([.0, .9, .75])
    return np.clip(c, 0, 1)


# --- znak studia: kaptur z płomieniem w kręgu, malowany pędzlem na murze ---
def mark(wall_raw):
    mx, my, mw, mh = A["mark"]
    s = 2
    g = Image.new("L", (mw * s, mh * s), 0)
    d = ImageDraw.Draw(g)
    r = np.random.default_rng(5)
    cx, cy, R = mw / 2, mw / 2 + 2, mw / 2 - 34

    def dab(x, y, w, v=255):
        d.ellipse([(x - w) * s, (y - w) * s, (x + w) * s, (y + w) * s], fill=v)

    n = 1500                                                   # krąg: jedno pociągnięcie z rozbiegiem
    for i in range(n):
        t = i / n
        a = np.radians(-62 + 341 * t)
        w = 13.5 * (1 - .62 * t**2.2) * (.90 + .14 * np.sin(t * 19))
        rr = R + 5 * np.sin(a * 2 + .6) - 9 * t
        dab(cx + rr * np.cos(a), cy + rr * np.sin(a), w)
    k = R / 100

    def poly(pts, v):
        d.polygon([((cx + x * k) * s, (cy + y * k) * s) for x, y in pts], fill=v)

    def bez(*segs):
        o = []
        for p0, p1, p2, p3 in segs:
            for t in np.linspace(0, 1, 40):
                o.append(tuple((1 - t)**3 * np.array(p0) + 3 * (1 - t)**2 * t * np.array(p1)
                               + 3 * (1 - t) * t * t * np.array(p2) + t**3 * np.array(p3)))
        return o
    poly(bez(((-7, -80), (22, -66), (44, -38), (42, 2)), ((42, 2), (42, 20), (66, 32), (72, 60)),
             ((72, 60), (30, 78), (-30, 78), (-72, 60)), ((-72, 60), (-66, 32), (-42, 20), (-42, 2)),
             ((-42, 2), (-44, -34), (-28, -62), (-7, -80))), 255)
    poly(bez(((0, -48), (22, -36), (29, -12), (27, 8)), ((27, 8), (24, 30), (10, 42), (0, 45)),
             ((0, 45), (-10, 42), (-24, 30), (-27, 8)), ((-27, 8), (-29, -12), (-22, -36), (0, -48))), 0)
    for x0, y0, x1, y1, w in ((-34, 40, -46, 66, 1.5), (34, 40, 45, 66, 1.4), (-14, 56, -17, 72, 1.2), (15, 57, 19, 71, 1.1)):
        d.line([((cx + x0 * k) * s, (cy + y0 * k) * s), ((cx + x1 * k) * s, (cy + y1 * k) * s)], fill=0, width=int(w * 3 * s))
    for x, y0, l, w in ((-58, 78, 46, 3.4), (12, 96, 58, 4.0), (49, 80, 30, 2.8), (-20, 97, 24, 2.6)):   # zacieki
        for t in np.linspace(0, 1, 90):
            dab(cx + (x + 1.2 * np.sin(t * 5)) * k, cy + y0 * k + l * t, w * (1.15 - .55 * t) + (1.5 if t > .93 else 0))
    f = Image.new("L", g.size, 0)
    df = ImageDraw.Draw(f)
    pts = bez(((3, -30), (6, -12), (17, 0), (14, 17)), ((14, 17), (11, 31), (-11, 31), (-14, 17)),
              ((-14, 17), (-15, 4), (-2, -4), (3, -30)))
    df.polygon([((cx + x * k) * s, (cy + y * k) * s) for x, y in pts], fill=255)

    def place(im_):
        a = np.zeros((H, W), np.float32)
        a[my:my + mh, mx:mx + mw] = np.asarray(im_.resize((mw, mh), Image.LANCZOS), np.float32) / 255
        # postrzępiony brzeg pędzla
        jx, jy = (noise(71, 9, 2) - .5) * 9, (noise(72, 9, 2) - .5) * 9
        return map_coordinates(a, [YY + jy, XX + jx], order=1)
    red, bone = place(g), place(f)
    ang = np.arctan2(YY - my - cy, XX - mx - cx)
    rad = np.hypot(YY - my - cy, XX - mx - cx)
    rr_ = np.random.default_rng(9).random(64).astype(np.float32)
    bris = np.interp((rad + 9 * noise(78, 70, 2)) * .32 % 63, np.arange(64), rr_)       # smugi włosia wzdłuż kręgu
    streak = .28 * bris * (.6 + .8 * noise(79, 90, 2)) + .72 * noise(77, 30, 4) + .03 * np.sin(ang * 3)
    lum = gf(wall_raw.mean(2), 1.0)
    rough = lum / (gf(lum, 26) + .02)                          # spoiny i wgłębienia kamienia
    hold = np.clip((rough - .52) / .30, 0, 1)

    def al(m, dry):
        return np.clip((m - .35) * 3.2, 0, 1) * np.clip(1.32 - dry * np.clip(streak - .42, 0, 1) * 3, .28, 1) * (.12 + .88 * hold)
    ar, ab = gf(al(red, 1.25), .8), gf(al(bone, .7), .8)
    tone = facet((.55 + .9 * noise(81, 60, 4))[..., None] * np.clip(rough, .72, 1.18)[..., None], C_FIG, 1, .16)
    fall = np.clip(1.10 - .00055 * np.hypot(XX - mx + 60, YY - my - 160), .7, 1.1)[..., None]
    cr = np.array([150, 24, 27], np.float32) / 255 * tone * fall
    cr = cr * (1 - .28 * np.clip(gf(red, 5) * 1.0 - .75, 0, 1)[..., None] * 2)
    cb = np.array([190, 194, 170], np.float32) / 255 * tone * fall
    a = np.maximum(ar, ab)[..., None]
    col = np.where(ab[..., None] > ar[..., None], cb, cr)
    rgba = np.concatenate([col, a * .92], 2)[my:my + mh, mx:mx + mw]
    return rgba


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    raw, dark, m = load("bg"), load("dark"), load("bg_m")
    bg = candle_flames(paint(raw, m, 1.0))
    dk = candle_flames(paint(dark, m, .05))
    im(bg).save(OUT / "studio_c_bg.png", optimize=True)
    im(dk).save(OUT / "studio_c_bg_dark.png", optimize=True)
    mk = mark(raw)
    im(mk).save(OUT / "studio_c_mark.png", optimize=True)
    n = len(A["frames"])
    strip = np.zeros((BH, BW * n, 4), np.float32)
    for i, (_p, lt, _s) in enumerate(A["frames"]):
        mm = full(f"m{i}", m)
        c = paint(full(f"f{i}", dark if lt < .5 else raw), mm, min(lt, 1.15) * .9)
        arm = facet(mm[..., 0:1], C_FIG, .5)
        det = facet((mm[..., 0:1] * mm[..., 2:3]), C_DET, .3)
        al = np.maximum(gf(arm, (.7, .7, 0)), gf(det, (.7, .7, 0)))
        strip[:, i * BW:(i + 1) * BW] = np.concatenate([c, al], 2)[BY:BY + BH, BX:BX + BW]
    strip[..., :3] *= strip[..., 3:] > 0
    im(strip).save(OUT / "studio_c_anim.png", optimize=True)
    a = strip[..., 3].reshape(BH, n, BW).max(1)
    print("zajęte:", np.where(a.max(0) > .02)[0][[0, -1]] + BX, np.where(a.max(1) > .02)[0][[0, -1]] + BY)
    preview(bg, dk, mk, strip)


def over(b, rgba, x, y, k=1.0):
    h, w = rgba.shape[:2]
    a = rgba[..., 3:] * k
    b[y:y + h, x:x + w] = b[y:y + h, x:x + w] * (1 - a) + rgba[..., :3] * a


def preview(bg, dk, mk, strip):
    rows = []
    nx, ny, nw, nh = A["name"]
    for i, k in ((0, 0.0), (4, 0.0), (9, 1.0)):
        b = dk * (1 - k) + bg * k
        if k:
            over(b, mk, A["mark"][0], A["mark"][1], k)
        over(b, strip[:, i * BW:(i + 1) * BW], BX, BY)
        p = im(b)
        if k:
            d = ImageDraw.Draw(p)
            f = ImageFont.truetype(str(REPO / "assets/fonts/BTSilkscreenPL.ttf"), A["font_px"])
            t = "CAMBODGAN STUDIOS"
            w = d.textlength(t, font=f)
            d.fontmode = "1"
            x, y = nx + (nw - w) / 2, ny + (nh - A["font_px"] * 1.25) / 2
            d.text((x + 4, y + 4), t, font=f, fill="#0d0c0f")
            d.text((x, y), t, font=f, fill="#f3d8d8")
            p.save(WORK / "kadr.png")
        rows.append(p)
    q = Image.new("RGB", (1920, 1440))
    q.paste(rows[2].resize((1600, 900), Image.LANCZOS), (160, 0))
    for j in range(2):
        q.paste(rows[j].resize((960, 540), Image.LANCZOS), (j * 960, 900))
    q.save(WORK / "podglad.png")


main()
