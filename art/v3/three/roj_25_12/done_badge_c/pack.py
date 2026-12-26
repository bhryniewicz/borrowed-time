"""Składanie odznaki z warstw three.js: python3 pack.py RAW OUT_ASSETS OUT_PODGLAD"""
import sys, json, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi
RAW, OUT, PRE = sys.argv[1:4]
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.join(HERE, "../../../../..")
T = {t["name"]: np.array([int(t["value"][i:i+2], 16) for i in (1, 3, 5)]) / 255
     for t in json.load(open(os.path.join(REPO, "assets/palette/tokens.json")))["color"]["tokens"] if t["value"][0] == "#"}
S, W, H = 24, 48, 52          # px renderu na px odznaki
SHIFT = -1                    # całość 1 px w dół: miejsce na łuk
yy, xx = np.mgrid[0:H * S, 0:W * S]; X = xx / S - W / 2; Y = H / 2 - yy / S - SHIFT

def load(n):
    a = np.asarray(Image.open(f"{RAW}/{n}.png").convert("RGBA")).astype(np.float32) / 255
    k = -SHIFT * S; b = np.zeros_like(a); b[k:] = a[:-k]; b[..., :3] *= b[..., 3:]; return b
def flat(alpha, c): return np.dstack([alpha[..., None] * c, alpha]).astype(np.float32)
def over(b, t): return t + b * (1 - t[..., 3:])
_C = {}
def dist(m):                  # odległość od maski, pamiętana (każda warstwa liczona raz)
    k = hash(m.tobytes())
    if k not in _C: _C[k] = ndi.distance_transform_edt(m).astype(np.float32)
    return _C[k]
def grow(a, r): return np.clip((r * S + .5) - dist(a < .5), 0, 1)
def soft(a, r):               # rozmycie liczone na 1/6 rozdzielczości
    h, w = a.shape; q = a.reshape(h // 6, 6, w // 6, 6).mean((1, 3)); q = ndi.gaussian_filter(q, r * S / 6)
    return np.asarray(Image.fromarray(q.astype(np.float32)).resize((w, h), Image.BILINEAR))
def add(b, a, c):             # światło: dokłada barwę i krycie
    o = b.copy(); a = np.clip(a, 0, 1)[..., None]
    o[..., :3] = o[..., :3] + a * c * (1 - o[..., :3]); o[..., 3:] = np.maximum(o[..., 3:], a * .9 + o[..., 3:] * (1 - a * .9)); return o
def tone(l, gain=1., gamma=1.):
    o = l.copy(); a = np.maximum(l[..., 3:], 1e-4); o[..., :3] = np.clip((l[..., :3] / a) ** gamma * gain, 0, 1) * l[..., 3:]; return o

L = {k: load(k) for k in ("l1_jar l1_metal l1_ghost jarmask metal glass ribbon arc0 arc1 ghost_idle ghost_squash ghost_jump").split()}
JM = L["jarmask"][..., 3]

def level1():
    o = np.zeros((H * S, W * S, 4), np.float32)
    ink = lambda l: tone(l, 1.35, 1.25)
    lid = grow(L["l1_metal"][..., 3], .45)
    for k in ("l1_jar", "l1_ghost"): o = over(o, ink(L[k]))
    o = over(over(o, flat(lid, T["iron-shadow"])), ink(L["l1_metal"]))
    # retusz: cienki stalowy rant na krawędziach od światła (na papierze ginie, na ciemnym tle trzyma sylwetkę)
    a = o[..., 3]; d = dist(a > .5) / S; gy, gx = np.gradient(ndi.gaussian_filter(a[::4, ::4], 2.5))
    up = np.asarray(Image.fromarray(np.clip((gy * 1.0 + gx * .55) * 9, 0, 1).astype(np.float32)).resize((W * S, H * S), Image.BILINEAR))
    r = np.clip(1 - np.abs(d - .55) / .5, 0, 1) * (.32 + .68 * up)
    o[..., :3] += (r * a)[..., None] * np.maximum(T["steel-dark"] - o[..., :3], 0); return o

def level2(ghost="ghost_idle", arc="arc0", power=1., lw=.75):
    v = T["void-deep"]; m = L["metal"]; rb = L["ribbon"]; g = L[ghost]
    o = flat(JM, np.ones(3)); t = np.clip((Y + 23) / 34, 0, 1)[..., None]
    o[..., :3] = JM[..., None] * ((T["grace-dark"] * .62) * (1 - t) + T["void-2"] * t)
    o[..., :3] *= (1 - .45 * soft(1 - JM, 1.6))[..., None]
    o = add(o, soft(g[..., 3], 2.4) * .42 * JM, T["grace"])
    o = over(o, flat(grow(g[..., 3], lw * .8), v)); o = over(o, g)
    o = over(o, L["glass"])
    o = over(o, flat(grow(m[..., 3], lw * .8), v)); o = over(o, tone(m, 1.02, 1.25))
    o = over(o, flat(grow(rb[..., 3], lw * .8), v)); o = over(o, tone(rb, .97, 1.3))
    o = over(flat(grow(o[..., 3], lw * 1.15), v), o)
    if arc:
        a = L[arc][..., 3]
        o = add(o, soft(a, 1.5) * 2.2 * power, T["volt"])
        o = over(o, flat(np.clip(grow(a, .55), 0, 1), T["volt"])); o = over(o, flat(a, T["volt"] * .15 + .85))
    return o

def shrink(o, k, sharp=.5):
    h, w = o.shape[0] // k, o.shape[1] // k
    f = Image.LANCZOS; ch = [np.asarray(Image.fromarray(o[..., i]).resize((w, h), f)) for i in range(4)]
    b = np.clip(np.dstack(ch), 0, 1); b = b + sharp * (b - ndi.gaussian_filter(b, (.8, .8, 0))); b = np.clip(b, 0, 1)
    b[..., 3][b[..., 3] < .06] = 0; a = b[..., 3:]
    rgb = np.where(a > 0, np.clip(b[..., :3] / np.maximum(a, 1e-4), 0, 1), 0)
    return Image.fromarray((np.dstack([rgb, a]) * 255 + .5).astype(np.uint8), "RGBA")

def empty(o1, k, r):
    """Puste miejsce: cienki, blady ślad obrysu (barwa `flesh-dark` – widać na papierze i na ciemnym)."""
    a = np.maximum(ndi.binary_fill_holes(o1[..., 3] > .5), 0).astype(np.float32)
    gh = L["l1_ghost"][..., 3]; line = lambda m, q: np.clip(grow(m, 0) - (dist(m > .5) > q * S), 0, 1)
    e = np.maximum(line(a, r), .7 * line(ndi.binary_fill_holes(gh > .5).astype(np.float32), r * .8))
    return shrink(flat(np.maximum(e * .62, a * .08), T["flesh-dark"]), k, 0)

def star(cx, cy, r, w):
    dx, dy = np.abs(X - cx), np.abs(Y - cy)
    return np.clip(np.maximum(w * (1 - dx / r) - dy, w * (1 - dy / r) - dx) * 3, 0, 1) * (dx < r) * (dy < r)

def gain():
    o1, o2 = level1(), level2()
    out = lambda o: shrink(o, 12)
    f0 = o1
    a = L["arc1"][..., 3]                                   # 1: iskra przeskakuje na czarnej odznace
    f1 = add(o1, soft(a, 2.2) * 2.6, T["volt"]); f1 = add(f1, soft(a, 7) * 2.2 * o1[..., 3], T["volt"])
    f1 = over(over(f1, flat(grow(a, .6), T["volt"])), flat(a, np.ones(3)))
    m = np.maximum(o2[..., 3], 0)                            # 2: rozbłysk – biała sylwetka w poświacie volt
    f2 = flat(soft(m, 1.1) * .85, T["volt"]); f2 = over(f2, flat(m, T["volt"] * .35 + .65))
    dk = np.maximum(grow(L["ghost_squash"][..., 3], 0), 0); f2 = over(f2, flat(dk * JM, T["volt-dark"]))
    f2 = over(f2, flat((grow(L["ghost_squash"][..., 3], .8) - dk) * JM, np.ones(3)))
    f2 = over(f2, flat(grow(a, .5), np.ones(3)))
    f3 = level2("ghost_squash", "arc1", 1.5)                 # 3: kolor wraca, duszek zaskoczony odbiciem
    f3[..., :3] += .34 * (f3[..., 3:] * (T['volt'] * .3 + .7) - f3[..., :3]) * (f3[..., :3].mean(2, keepdims=True) * 1.2 + .25); f3 = add(f3, soft(m, 1.2) * (1 - m) * .6, T["volt"])
    f4 = level2("ghost_jump", "arc1", 1.3)                   # 4: podskok, iskry
    for c in ((-17, 13, 4, .8), (18.5, 17, 5, .95), (20, -12, 3.5, .7), (-20.5, -4, 3, .6)): f4 = over(add(f4, soft(star(*c), .9) * 1.2, T["volt"]), flat(star(*c), np.ones(3)))
    return [out(f) for f in (f0, f1, f2, f3, f4, o2)]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); n = lambda s: os.path.join(OUT, f"done_badge_c_{s}.png")
    o1, o2 = level1(), level2()
    im = {"1": shrink(o1, 12), "2": shrink(o2, 12), "empty": empty(o1, 12, .7),
          "1_s": shrink(o1, 24, .7), "2_s": shrink(level2(lw=.8), 24, .8), "empty_s": empty(o1, 24, 1.)}
    for k, v in im.items(): v.save(n(k), optimize=True)
    fr = gain(); strip = Image.new("RGBA", (96 * 6, 104))
    for i, f in enumerate(fr): strip.paste(f, (96 * i, 0))
    strip.save(n("2_gain"), optimize=True)
    # podgląd
    P = Image.new("RGB", (1500, 1240), "#1b1a1d"); d = ImageDraw.Draw(P); paper = "#e6dcd8"
    d.rectangle((0, 0, 1000, 545), fill=paper); d.rectangle((1000, 440, 1500, 545), fill=paper)
    for i, o in enumerate((o1, o2)):
        b = shrink(o, 3, 0).resize((384 + 78, 416 + 84), Image.LANCZOS); P.paste(b, (20 + i * 490, 20), b)
    def put(im, x, y, k=1):
        q = im.resize((im.width * k, im.height * k), 0); P.paste(q, (x, y), q)
    for i, k in enumerate(("empty", "1", "2")):
        put(im[k + "_s"], 1030 + i * 70, 30); put(im[k], 1020 + i * 110, 110); put(im[k + "_s"], 1030 + i * 70, 460); put(im[k], 1240 + i * 85 - 10, 440)
        put(im[k + "_s"], 1010 + i * 160, 230, 3)
    for i, f in enumerate(fr): put(f, 10 + i * 200, 560, 2)
    z = "/tmp/claude-0/s/944135267093/scratchpad/ikony_ukonczenia/dzis.png"
    if os.path.exists(z):
        s = Image.open(z).convert("RGB"); x0, y0 = 121, 750
        s.paste(s.crop((90, 805, 600, 812)).resize((510, 54)), (90, 751))
        for i, k in enumerate(("2_s", "2_s", "1_s", "2_s", "1_s", "empty_s")): s.paste(im[k], (x0 + i * 76, y0), im[k])
        c = s.crop((30, 520, 650, 840)); P.paste(c, (10, 790)); c = s.crop((110, 740, 390, 812)); P.paste(c.resize((840, 216), 0), (645, 790))
        q = s.crop((330, 740, 590, 812)); P.paste(q.resize((780, 216), 0), (645, 1015))
    P.save(PRE)
