"""Surowe przebiegi three.js → panel bitewny w kratce 2 px i palecie panelu + plansze makiety w2."""
import sys, json
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
from symbole import SYM, ROOT
HERE = Path(__file__).resolve().parent
OUT = HERE.parent
RAW = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT / "raw"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
T = lambda n: np.array([int(TOK[n][i:i + 2], 16) for i in (1, 3, 5)], float)
W, H, w, h = 519, 1080, 260, 540
STONE = [T(n) for n in ("ink", "void-deep", "iron-shadow", "void", "pause-stripe", "void-2", "wall-seam", "panel", "ash-light")]
mix = lambda a, b, k: T(a) * (1 - k) + T(b) * k
STONE += [mix("ash-light", "bone-shade", .22)]
cool = lambda a, b, k: mix(a, b, k) * .70 + mix("wall-seam", "bone-shade", k * .55) * .30 * np.array([.92, 1.02, .98])  # zieleń z domieszką bieli
LIT = [cool("void", "grace-dark", k) for k in (.12, .26, .42, .6, .8, 1)] + [cool("grace-dark", "grace", .5)]
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16 - .5
BAY = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w]
font = lambda n, s: ImageFont.truetype(str(ROOT / f"assets/fonts/{n}.ttf"), s)
SHOT = np.array(Image.open(OUT / "shot00000009.png").convert("RGB")).astype(float) if (OUT / "shot00000009.png").exists() else np.zeros((1080, 1920, 3))  # zrzut tylko do plansz
OLD = SHOT[:, 1401:1920]


def raw(n):
    im = Image.open(RAW / f"{n}_000.png").convert("RGB").crop((1, 0, 1 + W * 2, H * 2))
    c = Image.new("RGB", (w * 4, h * 4)); c.paste(im, (0, 0)); c.paste(im.crop((W * 2 - 2, 0, W * 2, H * 2)), (W * 2, 0))
    return np.asarray(c.resize((w, h), Image.BOX)).astype(float) / 255


day, cnd, m1, m2 = (raw(k) for k in ("day", "candle", "m1", "m2"))
WALL = raw("m3")[..., 0] > .5 if (RAW / "m3_000.png").exists() else np.zeros((h, w), bool)
LUM = np.array([.3, .59, .11])
L, C = day @ LUM, cnd @ LUM
IRON, WAX, SEAL = (m1[..., i] > .5 for i in range(3))
PAPER, VOID, DARK = (m2[..., i] > .5 for i in range(3))
up = lambda a, k=2: np.repeat(np.repeat(a, k, 0), k, 1)
yy, xx = np.mgrid[0:h, 0:w]


def ramp(v, cols, d=.8):
    """v 0..1 → kolor z rampy z lekkim ditherem Bayera."""
    n = len(cols) - 1
    i = np.clip(np.round(v * n + BAY * d), 0, n).astype(int)
    return np.array(cols)[i]


def blur(a, s):
    return nd.gaussian_filter(a, s)


def stone_base():
    s = ~(WAX | SEAL | PAPER)
    v = np.sqrt(np.clip(L, 0, 1))
    lo, hi = np.percentile(v[s & ~VOID & ~DARK], (1, 99.3))
    v = np.clip((v - lo) / (hi - lo), 0, 1)
    edge = v - blur(v, 2.2)                    # krawędzie kamieni wyraźne jak w dzisiejszej ramie
    v = np.clip(v * .80 + edge * 1.25 + .03, 0, 1)
    v = np.where(IRON, np.clip(v * 1.08 + .04, 0, 1), v)
    v = np.where(WALL, .10 + v * .52, v)      # mur w głębi cichy, jak dziś
    v = np.where(yy > 516, v * .72, v)         # dół gaśnie jak dziś
    return v


VAL = stone_base()
CV = np.clip(np.sqrt(np.clip(C, 0, 1)), 0, 1)

RUNES = ["1...1 1..1. 1.1.. 11... 1.1.. 1..1. 1...1", "..1.. .111. 1.1.1 ..1.. ..1.. ..1.. ..1..", "1...1 11..1 1.1.1 1..11 1...1 1...1 1...1",
         "1.... 11... 1.1.. 1..1. 1.1.. 11... 1....", "..1.. .1.1. 1...1 .1.1. ..1.. .1.1. 1...1", "1...1 .1.1. ..1.. 1.1.1 ..1.. .1.1. 1...1",
         "1..1. 1.1.1 11..1 1.... 1.... 1.... 1....", "..1.1 ..11. ..1.. .11.. 1.1.. ..1.. ..1..", "1.1.1 1.1.1 .111. ..1.. ..1.. ..1.. ..1..",
         "11111 1...1 .1.1. ..1.. .1.1. 1...1 11111", "1.... 1.1.. 11.1. 1...1 1.... 1.... 1....", "..1.. .1.1. 1...1 1...1 .1.1. ..1.. 11111"]
SLOTX, SLOTY = (116, 215, 315), (247, 356, 465)
CANDLES = [(30, 202, 46), (57, 202, 76), (84, 202, 36), (434, 202, 40), (461, 202, 72), (488, 202, 44), (17, 668, 58), (40, 668, 38), (64, 668, 24), (454, 668, 26), (478, 668, 36), (502, 668, 54)]
FLAMES = ["...1.... ..11.... ..121... .1221... .12321.. 123331.. 123331.. .12321.. ..121...", "....1... ...11... ..121... ..1221.. .12321.. .123331. .123331. ..12321. ...121.."]
FC = {"1": T("grace"), "2": mix("grace", "bone", .6), "3": T("bone")}
RED = [mix("void", "scab", .45), mix("void", "scab", .8)]


def dim(px, a, col):  # zlanie w kratce
    return px * (1 - a[..., None]) + np.array(col) * a[..., None]


def tile(sym=None, win=False, dark=0.0, squash=1.0):
    """Kamienna tabliczka w stylu wspólnego bębna: 29×33 komórki po 3 px."""
    n, m = 29, 33
    y, x = np.mgrid[0:m, 0:n]
    cut = lambda o, c: (x >= o) & (x < n - o) & (y >= o) & (y < m - o) & (np.minimum(x - o, n - 1 - o - x) + np.minimum(y - o, m - 1 - o - y) >= c)
    a = np.zeros((m, n, 4))
    hi, fill, lo = T("ash-light"), mix("panel", "ash-light", .42), T("panel")
    a[cut(0, 3)] = [*T("void-deep"), 255]
    body = cut(1, 3); a[body, :3] = fill
    a[body & ~cut(2, 3), :3] = T("panel")
    a[body & (y == 1), :3] = mix("ash-light", "bone-shade", .14); a[body & (x == 1), :3] = hi
    a[body & (y == 2) & (x < 9), :3] = hi
    inn, inn2 = cut(3, 3), cut(4, 3)
    a[inn & ~inn2, :3] = T("wall-seam")                                     # ryty wewnętrzny stopień
    a[inn & ~inn2 & ((y >= m - 4) | (x >= n - 4)), :3] = mix("ash-light", "bone-shade", .10)
    for (sx, sy, sw, sh, c) in ((6, 6, 4, 1, "panel"), (20, 7, 4, 1, "ash-light"), (5, 25, 2, 2, "panel"), (21, 26, 4, 1, "panel"), (7, 28, 3, 1, "ash-light"), (22, 20, 2, 1, "panel")):
        a[sy:sy + sh, sx:sx + sw, :3] = T(c)
    if win:
        rim = body & ~cut(2, 3)
        a[inn & ~inn2, :3] = T("grace-dark"); a[rim, :3] = T("grace"); a[rim & ((y == 1) | (x == 1)), :3] = T("bone")
        a[inn2, :3] = a[inn2, :3] * .7 + T("grace-dark") * .3
    if sym is not None:
        s = SYM[sym] if isinstance(sym, str) else sym
        sl = a[2:30, 0:28]; k = s[..., 3:] > 0
        sh = np.roll(s[..., 3] > 0, (1, 1), (0, 1))
        sl[sh & (sl[..., 3] > 0), :3] = T("wall-seam")
        sl[..., :3] = np.where(k, s[..., :3], sl[..., :3])
    if dark:
        a[..., :3] = a[..., :3] * (1 - dark) + T("void-deep") * dark
    im = Image.fromarray(a.round().astype(np.uint8), "RGBA").resize((n * 3, m * 3), 0)
    if squash < 1:
        c = Image.new("RGBA", im.size); q = im.resize((im.width, max(6, int(im.height * squash) // 3 * 3)), 0)
        c.paste(q, (0, (im.height - q.height) // 2)); im = c
    return im


def engrave(d_im, xy, text, f, col, shadow=(0, 0, 0)):
    d = ImageDraw.Draw(d_im); d.fontmode = "1"
    x, y = xy
    d.text((x, y - 2), text, font=f, fill=tuple(int(v) for v in shadow), anchor="mm")
    d.text((x, y), text, font=f, fill=tuple(int(v) for v in col), anchor="mm")


def panel(syms, win=None, active=(), purged=0, runes=True, light=1.0, plaque=None, squash=1.0, clock="shot", nums=("64", "41", "12"), wave=True, old_tiles=False):
    glow = np.zeros((h, w))
    v = VAL.copy()
    px = ramp(v, STONE, .75)
    rust = IRON & (v > .62) & (((xx * 7 + yy * 13) % 11) < 3)
    px[rust] = T("flesh-dark")
    px[VOID] = T("void-deep"); px[DARK & ~IRON] = ramp(np.clip(VAL * .5 + .1, 0, .5), STONE)[DARK & ~IRON]
    # wosk, lak, papier
    g = np.zeros((h, w))
    for x, b, hh in CANDLES:
        k = (abs(xx * 2 - x) < 12) & (yy * 2 < b + 1) & (yy * 2 > b - hh - 4)
        g[k] = 1 - (yy[k] * 2 - (b - hh)) / 90
    wl = np.sqrt(np.clip(L, 0, 1)); wl = wl / wl[WAX].max()
    wv = np.clip(wl * .62 + (g * .42 - .02) * light - .12 * (1 - light), 0, 1) ** 1.35
    px[WAX] = ramp(wv, [T("void-2"), mix("panel", "flesh-dark", .6), T("flesh-dark"), T("flesh"), T("bone-shade"), T("bone")], .5)[WAX]
    q = np.sqrt(np.clip(L, 0, 1)); q = (q - q[SEAL].min()) / np.ptp(q[SEAL]) if SEAL.any() else q
    px[SEAL] = ramp(np.clip(q * 1.05 - .12, 0, 1), [T("scab-dark"), T("scab"), T("scab"), T("blood"), T("blood"), T("alarm")], .3)[SEAL]
    q = np.sqrt(np.clip(L, 0, 1)); q = q / q[PAPER].max()
    px[PAPER] = ramp(np.clip(q * 1.25 - .45, 0, 1), [T("wall-seam"), mix("panel", "flesh-dark", .7), T("flesh-dark"), T("flesh"), T("flesh"), mix("flesh", "bone-shade", .6)], .35)[PAPER]
    for m, d in ((WAX, 1), (SEAL, 1), (PAPER, 1)):
        px[nd.binary_dilation(m, np.ones((3, 3))) & ~m & ~WAX & ~SEAL & ~PAPER] = T("void-deep")
    # pismo na plombach i znak na laku
    for cx in (22, 236):
        for j, yl in enumerate(range(372, 396, 4)):
            for i in range(-5, 5 - (j * 3) % 4):
                X_ = cx + i
                if PAPER[yl, X_] and (i + j * 2) % 5 != 3: px[yl, X_] = T("panel")
        for j, r in enumerate(["1...1", "1...1", "1...1", "1...1", ".111."]):
            for i, c in enumerate(r):
                if c == "1": px[356 + j, cx - 2 + i + (1 if cx < 99 else 1)] = T("scab-dark")
    # światło świec na kamieniu: zimna zieleń łaski
    if light > 0:
        st = ~(WAX | SEAL | PAPER | VOID)
        s = np.clip(CV * 1.35 - .40, 0, 1) * light
        s = s * (.35 + .9 * v)
        lv = np.clip(np.round(s * 7.5 + BAY * .9), 0, 7).astype(int)
        lit = np.array([T("void")] + LIT)[lv]
        k = st & (lv > 0) & (lit @ LUM > px @ LUM - 6)
        px[k] = (lit * .72 + px * .28)[k]
        hl = np.zeros((h, w))
        for x, b, hh in CANDLES:
            d = np.hypot(xx * 2 - x, (yy * 2 - (b - hh - 12)))
            hl = np.maximum(hl, np.clip(1 - d / 58, 0, 1))
        a = np.clip(np.round((hl ** 1.6 * 4 + BAY * .8)), 0, 4) / 4 * .42 * light
        a[WAX] *= .15
        px = dim(px, a, mix("grace", "bone", .3))
        for i, (x, b, hh) in enumerate(CANDLES):
            f = FLAMES[i % 2].split()
            x0, y0 = x // 2 - 3, (b - hh) // 2 - 9
            for j, r in enumerate(f):
                for q_, c in enumerate(r):
                    if c != ".": px[y0 + j, min(w - 1, x0 + q_)] = FC[c]
            px[y0 + 9, x // 2] = T("void-deep")
    else:
        for x, b, hh in CANDLES: px[(b - hh) // 2 - 2:(b - hh) // 2 + 1, x // 2] = T("void-deep")
    # krąg run: czerwień = siła fali/bossa, zieleń = odczynione
    rn = []
    SEEN = [2, 3, 4, 5, 10, 14, 15, 16, 17, 18, 19, 20, 21, 22]  # reszta pod kapturem, zegarem i wajchą
    for ord_, n in enumerate(SEEN):
        a = np.pi / 2 - n * np.pi * 2 / 24
        X0, Y0 = 259 + 232.5 * np.cos(a), 405 - 232.5 * np.sin(a)
        cx, cy = int(X0 // 2), int(Y0 // 2)
        gl = RUNES[(n * 5) % 12].split()
        on = runes if isinstance(runes, bool) else ord_ < runes * len(SEEN)
        ok = ord_ < purged
        rn.append((X0, Y0, gl, on, ok))
        if on:
            b = np.clip(1.25 - np.hypot(xx * 2 - X0, yy * 2 - Y0) / 15, 0, 1)
            px = dim(px, np.clip(np.round(b * 3 + BAY * .9), 0, 3) / 3 * .6, T("grace-dark") if ok else mix("scab-dark", "scab", .55))
    if win is not None:  # listwy gwiazdy i obręcz zapalone, promień przez trafiony rząd
        r = np.hypot(xx * 2 - 259, yy * 2 - 405)
        ir = IRON & (r < 218) & (yy < 300)
        px[ir] = ramp(np.clip(VAL * 1.15 + .1, 0, 1), [T("grace-dark"), T("grace"), mix("grace", "bone", .5), T("bone")], .5)[ir]
        b = blur(ir.astype(float), 2.2); a = np.clip(np.round(b * 5 + BAY * .7), 0, 3) / 3 * .5
        a[~(DARK | (r > 208) & (r < 256))] = 0; px = dim(px, a, T("grace-dark"))
    big = up(px)[:H, :W]
    im = Image.fromarray(np.clip(big, 0, 255).round().astype(np.uint8))
    d = ImageDraw.Draw(im)
    t = lambda n: tuple(int(q) for q in T(n))
    for X0, Y0, gl, on, ok in rn:  # runy w kratce 3 px, jak symbole
        for ps in (0, 1):
            for j, r in enumerate(gl):
                for i, c in enumerate(r):
                    if c == "1":
                        x, y = int(X0) - 7 + i * 3, int(Y0) - 10 + j * 3
                        if ps == 0: d.rectangle((x + 2, y + 2, x + 4, y + 4), fill=t("void-deep") if on else t("ash-light"))
                        else: d.rectangle((x, y, x + 2, y + 2), fill=(t("grace") if j else tuple(int(q) for q in mix("grace", "bone", .6))) if on and ok else t("alarm") if on else t("void-deep"))
    # prowadnice między tabliczkami (jak łańcuch wspólnego bębna)
    for yg in (351, 460):
        for x0, x1 in [(112, 128), (131, 187), (190, 228), (231, 287), (290, 328), (331, 387), (390, 406)]:
            d.rectangle((x0, yg - 4, x1 - 1, yg + 4), fill=t("panel")); d.rectangle((x0, yg - 4, x1 - 1, yg - 2), fill=t("ash-light")); d.rectangle((x0, yg + 2, x1 - 1, yg + 4), fill=t("wall-seam"))
    for xg in (209, 309):
        for y0, y1 in [(243, 262), (265, 329), (332, 346), (356, 372), (375, 437), (440, 455), (465, 481), (484, 546), (549, 567)]:
            d.rectangle((xg - 3, y0, xg + 2, y1 - 1), fill=t("panel")); d.rectangle((xg - 3, y0, xg - 1, y1 - 1), fill=t("ash-light"))
    if win is not None:  # promień
        yb = SLOTY[win] + 49
        ov = np.array(im).astype(float); Y_, X_ = np.mgrid[0:H, 0:W]
        dy = abs(Y_ // 3 * 3 + 1 - yb); r = np.hypot(X_ - 259, Y_ - 405)
        for wd, a, c in ((15, .35, T("grace-dark")), (9, .6, T("grace")), (3, 1, T("bone"))):
            k = (dy < wd) & (r < 210); ov[k] = ov[k] * (1 - a) + c * a
        im = Image.fromarray(ov.round().astype(np.uint8))
    for r in range(3):
        for c in range(3):
            tl = tile(syms[r][c], win=(win == r), dark=(.5 if win is not None and win != r else 0), squash=squash)
            im.paste(tl, (SLOTX[c], SLOTY[r]), tl)
    # kaptur i lampki z gry
    ha = np.array(Image.open(ROOT / "assets/ui/side_panel/hood/hood_a.png").convert("RGBA").resize((200, 160), Image.BOX))[..., 3] / 255.
    yy1, xx1 = np.mgrid[0:160, 0:200]
    ha = np.where((ha > .8) & (yy1 < 156), 1, 0)
    ha = nd.binary_opening(ha, iterations=2).astype(float)
    face = np.hypot((xx1 - 100) / 53, (yy1 - 84) / 62) < 1.0
    shoulders = yy1 > 100
    ha = ha * (face | shoulders)
    lamps = (yy1 + 40 > 176) & (yy1 + 40 < 193) & (xx1 > 32) & (xx1 < 170)
    arr = np.array(im).astype(float)
    reg = arr[40:200, 160:360]; src = OLD[40:200, 160:360]
    sh = np.clip(blur(ha, 6) * .9, 0, .75)[..., None]
    reg[:] = reg * (1 - sh)
    reg[:] = np.where((ha > 0)[..., None] | lamps[..., None] & (src.max(-1, keepdims=True) > 60), src, reg)
    # zegar i liczniki – wnętrza z gry
    vm = up(VOID)[:H, :W]
    if clock == "shot":
        box = np.zeros((H, W), bool); box[612:672, 172:350] = True
        k = box & vm & (OLD.max(-1) > 60) | box & vm & False
        arr[box & vm] = T("void-deep"); k2 = nd.binary_dilation(k, np.ones((3, 3))) & box & vm
        arr[k2] = np.where((OLD.max(-1) > 60)[..., None], OLD, 0)[k2]
    im = Image.fromarray(arr.round().astype(np.uint8))
    f24 = font("BTSilkscreenPL", 24)
    for i, (ic, xc) in enumerate((("cur-blood", 159), ("cur-soul", 261), ("cur-slots", 361))):
        s = Image.open(ROOT / f"assets/ui/side_panel/v6/cur/{ic}.png").convert("RGBA")
        im.paste(s, (xc - s.width // 2, 736 - s.height // 2), s)
        engrave(im, (xc + 2, 780), nums[i], f24, T("void-deep"), T("void-deep")); engrave(im, (xc, 778), nums[i], f24, T("bone-shade"), T("bone-shade")) if 0 else ImageDraw.Draw(im)
        dd = ImageDraw.Draw(im); dd.fontmode = "1"; dd.text((xc + 3, 782), nums[i], font=f24, fill=(0, 0, 0), anchor="mm"); dd.text((xc, 779), nums[i], font=f24, fill=t("bone-shade"), anchor="mm")
    # arkada zaklęć
    arr = np.array(im).astype(float)
    Y_, X_ = np.mgrid[0:H, 0:W]; by = np.tile(B4, (H // 8 + 1, W // 8 + 1)); by = up(by)[:H, :W]
    for i, k in enumerate(SYM):
        xc = 259 + (i - 2.5) * 76
        on = k in active
        nm = vm & (abs(X_ - xc) < 34) & (Y_ > 850) & (Y_ < 970)
        if on:
            dd = np.clip(1.15 - np.hypot((X_ // 2 * 2 - xc) / 44, (Y_ // 2 * 2 - 908) / 66), 0, 1)
            lv = np.clip(np.round(dd * 5 + by * .9), 0, 5).astype(int)
            arr[nm] = np.array([mix("void", "grace-dark", .3), mix("void", "grace-dark", .5), T("grace-dark"), mix("grace-dark", "grace", .5), T("grace"), mix("grace", "bone", .45)])[lv][nm]
            hl = np.clip(1 - np.hypot((X_ // 2 * 2 - xc) / 62, (Y_ // 2 * 2 - 905) / 92), 0, 1)
            a = np.clip(np.round(hl * 4 + by), 0, 3) / 3 * .5; a[nm] = 0
            arr = arr * (1 - a[..., None]) + mix("grace-dark", "grace", .4) * a[..., None]
        else:
            lv = np.clip(np.round((Y_ - 850) / 120 * 2 + by * .8), 0, 2).astype(int)
            arr[nm] = np.array([T("void-deep"), T("iron-shadow"), T("void")])[lv][nm]
        s = SYM[k].copy()
        if not on:
            lu = s[..., :3] @ LUM
            mono = np.array([T("ink"), T("wall-seam"), T("panel"), mix("ash-light", "flesh-dark", .25), T("flesh-dark")])
            idx = np.digitize(lu, (30, 60, 115, 190)); s[..., :3] = mono[idx].round()
            dk = (SYM[k][..., 0] > 100) & (SYM[k][..., 1] < 40); s[dk, :3] = T("panel")
        im = Image.fromarray(arr.round().astype(np.uint8)); si = Image.fromarray(s).resize((56, 56), 0)
        im.paste(si, (int(xc) - 28, 880), si); arr = np.array(im).astype(float)
        x0 = int(xc) - 22
        arr[948:956, x0 - 2:x0 + 46] = T("ink"); arr[950:954, x0:x0 + 44] = T("void-2")
        if on: arr[950:954, x0:x0 + 34] = T("grace"); arr[950:951, x0:x0 + 34] = T("bone")
    im = Image.fromarray(arr.round().astype(np.uint8))
    engrave(im, (259, 1009), plaque or "UNDEVIL INC.", f24, T("bone") if plaque else mix("ash-light", "flesh-dark", .35), T("ink"))
    # wajcha z gry
    wall = Image.open(ROOT / "assets/ui/side_panel/v6/side-panel-top-wall.png").convert("RGB")
    mk = Image.new("L", (W, H), 0); P = [(422, 496), (449, 493), (453, 500), (480, 503), (480, 530), (489, 524), (497, 526), (500, 531), (500, 550), (496, 555), (480, 553), (479, 577), (453, 582), (446, 594), (422, 588)]
    ImageDraw.Draw(mk).polygon(P, fill=255)
    big = Image.new("RGB", (W, H)); big.paste(wall)
    sh = Image.fromarray((np.clip(blur(np.array(mk) / 255., 6), 0, .7) * 255).astype(np.uint8)); im.paste((0, 0, 0), (0, 0, W, H), Image.fromarray(np.roll(np.array(sh), 5, 0)))
    im.paste(big, (0, 0), mk)
    for n, p in (("side-panel-lever", (453, 421)), ("side-panel-lever-knob", (470, 387))):
        s = Image.open(ROOT / f"assets/ui/side_panel/v6/{n}.png").convert("RGBA")
        im.paste((0, 0, 0), (p[0] + 3, p[1] + 4), s.split()[3].point(lambda q: q // 2)); im.paste(s, p, s)
    # menu z gry
    arr = np.array(im); Y_, X_ = np.mgrid[0:H, 0:W]; k = np.hypot(X_ - 486.5, Y_ - 33.5) < 20.5; arr[k] = OLD[k]
    return Image.fromarray(arr)


IDLE = [["rain", "bell", "time"], ["bolt", "censer", "evict"], ["time", "bolt", "rain"]]
TRIO = [["rain", "bell", "time"], ["bolt", "bolt", "bolt"], ["censer", "evict", "rain"]]
if __name__ == "__main__":
    a = panel(IDLE, purged=5); a.save(OUT / "_idle.png")
    b = panel(TRIO, win=1, active=("bolt",), purged=8, plaque="PIORUNY"); b.save(OUT / "_trio.png")
    s = Image.new("RGB", (W * 3 + 40, H)); s.paste(Image.fromarray(OLD.astype(np.uint8)), (0, 0)); s.paste(a, (W + 20, 0)); s.paste(b, (2 * W + 40, 0)); s.save(OUT / "_cmp.png")
