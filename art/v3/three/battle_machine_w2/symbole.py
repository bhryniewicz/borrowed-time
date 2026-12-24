"""6 symboli bitewnych, płótno 28×28 komórek (3 px na bębnie, 2 px w arkadzie zaklęć)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
ROOT = Path("/home/user/borrowed-time")
sys.path.insert(0, str(ROOT / "art/v3"))
import gen_drum_symbols as D
from scipy import ndimage as nd
D.KEYS.update({"G": "grace", "g": "grace-dark"})
H = lambda k: tuple(int(D.TOK[D.KEYS[k]][i:i + 2], 16) for i in (1, 3, 5))


def cells(a):
    """Art → tablica RGBA 28×28 z obrysem void."""
    c = a.c
    out = np.zeros((28, 28, 4), np.uint8)
    out[nd.binary_dilation(c != ".", np.ones((3, 3)))] = H("V") + (255,)
    for k in D.KEYS:
        out[c == k] = H(k) + (255,)
    return out


def game(name):
    im = Image.open(ROOT / f"assets/ui/reels/{name}.png").convert("RGBA")
    return np.array(im)[1::3, 1::3]


def overlay(base, art):
    o = cells(art)
    return np.where(o[..., 3:] > 0, o, base)


def watch():
    a = D.Art(28, 28)
    b = game("sym_hourglass")
    a.put(17, 16, """
...GGG...
...GGG...
...GGG...
GGGGGGGGG
GGGGGGGGG
ggggggggg
...GGG...
...GGG...
...ggg...
""")
    w = np.roll(b, -2, 1)
    return overlay(w, a)


def bell():
    a = D.Art(28, 28)
    a.solid(a.ell(14, 23.6, 2.6, 2.4), "SDrR", 2)
    a.solid(a.ell(14, 4, 3, 2.8) & ~a.ell(14, 4, 1.2, 1.1), "fFbB", 1.6)
    body = a.ell(14, 11, 6, 5.6) | a.poly((8, 11), (20, 11), (21, 16), (23.4, 20), (4.6, 20), (7, 16))
    a.solid(body, "fFbbBB", 5)
    a.solid(a.box(4, 20, 24, 23), "fFbB", 2)
    a.fill(a.box(4, 19, 24, 20) & (a.c != "."), "f")
    a.put(12, 10, "..r..\n..r..\nrrrrr\n..r..\n..r..\n..r.."[:35])
    for m in (1, -1):  # fale dźwięku
        for r, y0, y1 in ((0, 9, 14), (3, 7, 16)):
            x = 14 + m * (9.5 + r)
            x = int(x) if m > 0 else int(np.ceil(x)) - 1
            a.fill(a.box(x, y0, x + 1, y1), "B" if r == 0 else "b")
            a.c[y0 - 1, x - m] = a.c[y1, x - m] = "b" if r == 0 else "F"
    return cells(a)


def evict():
    """Nakaz eksmisji: druk z łbem demona, przybity gwoździem, z lakiem."""
    a = D.Art(28, 28)
    a.fill(a.poly((5, 4), (22, 3), (23, 25), (6, 26)), "b")
    a.fill(a.poly((5, 4), (20, 3), (21, 23), (6, 25)), "B")
    a.put(8, 7, """
V.........V
VV.......VV
VVV.VVV.VVV
.VVVVVVVVV.
.VVVVVVVVV.
.VRRVVVRRV.
.VVRRVRRVV.
..VVVVVVV..
..VBVBVBV..
...V.V.V...
""")
    a.fill(a.box(8, 19, 15, 20), "F"); a.fill(a.box(8, 21, 14, 22), "F"); a.fill(a.box(8, 23, 14, 24), "F")
    s = a.ell(19.5, 21.5, 4.4, 4.2)
    a.solid(s, "SDrR", 2)
    a.put(18, 20, ".S.\nSSS\n.S.\n.S."[:15])
    a.solid(a.ell(13.5, 3.6, 2.4, 2.2), "Wafb", 2)
    return cells(a)


def censer():
    a = D.Art(28, 28)
    for x in (8, 20):  # łańcuchy
        pts = [(14 + (x - 14) * t / 9, 3 + t * 1.15) for t in range(10)]
        for i, (px, py) in enumerate(pts):
            a.c[int(py), int(px)] = "B" if i % 2 == 0 else "F"
    a.solid(a.ell(14, 2.6, 2.4, 2.2) & ~a.ell(14, 2.6, .9, .9), "FbB", 1)
    a.solid(a.poly((14, 7.5), (16, 11), (21, 14.5), (7, 14.5), (12, 11)), "fFbB", 3)
    a.solid(a.ell(14, 18.6, 8, 5) & ~a.box(0, 0, 28, 15), "fFFbB", 4)
    a.fill(a.box(6, 14, 22, 15), "f")
    a.solid(a.poly((12, 23), (16, 23), (18.5, 26), (9.5, 26)), "fFb", 2)
    a.put(9, 17, "R.R.R.R.R.\nR.R.R.R.R.\nr.r.r.r.r."[:32])
    a.put(12, 11, "V.V.\n")if 0 else None
    # dym łaski
    a.put(20, 1, "...G..\n..GG..\n.GGg..\n.Gg...\n.GG...\n..GG..\n..gGG.\n...GG.\n..GGg.\n.GGg..\n.Gg...")
    a.put(3, 4, "..G.\n.GG.\nGGg.\nGg..\nGG..\ngGG.\n.gG.\n.GG.\nGGg.\nGg..")
    return cells(a)


SET = [("bolt", lambda: game("sym_bolt")), ("rain", lambda: game("sym_rain")), ("time", watch), ("bell", bell), ("evict", evict), ("censer", censer)]
SYM = {k: f() for k, f in SET}
if __name__ == "__main__":
    o = Image.new("RGB", (28 * 8 * 6, 28 * 8 + 90), (53, 52, 65))
    for i, k in enumerate(SYM):
        im = Image.fromarray(SYM[k]); b = im.resize((224, 224), 0); o.paste(b, (i * 224, 0), b)
        b = im.resize((84, 84), 0); o.paste(b, (i * 224, 228), b); b = im.resize((56, 56), 0); o.paste(b, (i * 224 + 100, 228), b)
    o.save("../_syms.png")
