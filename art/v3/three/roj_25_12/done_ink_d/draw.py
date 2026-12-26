"""done_ink_d: stempel tuszem (1), ten sam rysunek pomalowany plasko (2), blady zarys (empty).
Uzycie: python3 draw.py <katalog_wyjsciowy> <podglad.png>"""
import json, sys, math, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
ROOT = pathlib.Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.load(open(ROOT/"assets/palette/tokens.json"))["color"]["tokens"]}
rgb = lambda n: tuple(int(TOK[n][i:i+2], 16) for i in (1, 3, 5))
K = 16                      # nadprobkowanie; uklad rysunku = 48x52
W, H = 48*K, 52*K
rng = np.random.default_rng(7)

def new(): return Image.new("L", (W, H), 0)
def axis(p, q):             # (wzdluz, w poprzek) -> plotno
    L = math.dist(p, q); ux, uy = (q[0]-p[0])/L, (q[1]-p[1])/L
    return lambda u, v: ((p[0]+ux*u-uy*v-1)*K, (p[1]+uy*u+ux*v+1.5)*K)
def poly(m, f, pts, c=255): ImageDraw.Draw(m).polygon([f(*p) for p in pts], fill=c)
def line(m, f, pts, w, c=255):
    P = [f(*p) for p in pts]; d = ImageDraw.Draw(m); r = w*K/2
    d.line(P, fill=c, width=int(w*K), joint="curve")
    for x, y in P: d.ellipse((x-r, y-r, x+r, y+r), fill=c)
def noise(cell):
    n = rng.random((H//cell+3, W//cell+3))*255
    return np.asarray(Image.fromarray(n.astype("uint8")).resize((W, H), 3), float)/255-.5
def wobble(m, amp, cell):   # nierowna krawedz
    a = np.asarray(m); yy, xx = np.mgrid[:H, :W]
    dx, dy = (noise(cell)*2*amp*K for _ in "xy")
    return Image.fromarray(a[np.clip(yy+dy, 0, H-1).astype(int), np.clip(xx+dx, 0, W-1).astype(int)])
grow = lambda m, r: m.filter(ImageFilter.GaussianBlur(r*K/2)).point(lambda v: 255 if v > 12 else 0)

ink, red, green, bone = new(), new(), new(), new()
# miotla: lewy dol -> prawa gora
b = axis((6, 46), (42, 6))
bris = [(36, -3), (41, -6.5), (53, -8), (53, 8), (41, 6.5), (36, 3)]
line(ink, b, [(0, 0), (37, 0)], 4.4)
poly(red, b, bris)
line(ink, b, bris+[bris[0]], 2.4)
line(ink, b, [(36.5, -3), (36.5, 3)], 4.2)
for v in (-2.7, 2.7): line(ink, b, [(45, v), (53, v)], 1.9)
# chwytak: prawy dol -> lewa gora, z przerwa przy skrzyzowaniu
g = axis((42, 46), (6, 6))
gr = new(); line(gr, g, [(0, 0), (36, 0)], 4.4)
cut = new(); line(cut, g, [(18, 0), (31, 0)], 7.6)
ink = ImageChops.subtract(ink, cut)
for s in (-1, 1): line(gr, g, [(36, 0), (41, 7.5*s), (47, 7.5*s), (52, 3.2*s)], 4)
ink = ImageChops.lighter(ink, gr)
# ektoplazma w szczekach
poly(green, g, [(38, 0), (41.5, -5.5), (46, -5.5), (50, -1.5), (50, 1.5), (46, 5.5), (41.5, 5.5)])

ink = wobble(ink, .5, 3*K)
n = noise(int(1.3*K)); ink = Image.fromarray((np.asarray(ink)*(n < .44)).astype("uint8"))   # ubytki tuszu
def paint(m, dx, dy):       # farba: plaska plama, ciut wieksza i przesunieta
    return wobble(grow(m, .7), .7, 5*K).transform((W, H), Image.AFFINE, (1, 0, -dx*K, 0, 1, -dy*K))
colors = [("blood", paint(red, .9, .7)), ("grace", paint(green, .8, .8))]

def layer(col, mask, size, op=1.0):
    im = Image.new("RGBA", size, col+(0,)); im.putalpha(mask.resize(size, 4).point(lambda v: int(v*op))); return im
out = pathlib.Path(sys.argv[1]); res = {}
for size, suf in (((96, 104), ""), ((48, 52), "_s")):
    one = layer(rgb("void"), ink, size)
    two = Image.new("RGBA", size, rgb("void")+(0,))
    for c, m in colors: two.alpha_composite(layer(rgb(c), m, size))
    two.alpha_composite(one)
    for name, im in (("empty", layer(rgb("flesh-dark"), ink, size, .24)), ("1", one), ("2", two)):
        im.save(out/f"done_ink_d_{name}{suf}.png"); res[name+suf] = im
P = Image.new("RGB", (960, 520), (235, 225, 218))
for i, s in enumerate(("empty", "1", "2")):
    im = res[s+"_s"]; big = im.resize((288, 312), 0); P.paste(big, (10+i*316, 10), big)
    P.paste(im, (30+i*70, 400), im)
    im2 = im.resize((96, 104), 0); P.paste(im2, (270+i*110, 370), im2)
    im = res[s]; P.paste(im, (620+i*110, 370), im)
P.save(sys.argv[2])
