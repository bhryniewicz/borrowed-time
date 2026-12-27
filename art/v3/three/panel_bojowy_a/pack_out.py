"""Zapis kompletu wariantu a: rama i ołtarz (bez ładunku), nakładki świateł, taśmy, wskazówki, podgląd złożenia."""
import json

import numpy as np
from PIL import Image
from scipy import ndimage as nd

TANK = (17, 633, 77, 773)  # okienko lewego zbiornika [x0, y0, x1, y1)
TX = 47
PIPE = (0, 820, 519, 838)
GEAR = [(34, 250, 98, 560), (421, 250, 485, 560)]
TF, PF = 12, 12


def sheet(fs):
    o = Image.new(fs[0].mode, (fs[0].width * len(fs), fs[0].height))
    for i, f in enumerate(fs):
        o.paste(f, (i * f.width, 0))
    return o


def sprite(P, n, crop):
    q = P.shade(n)
    t = np.rint((q["t"] / np.maximum(q["a"], .01) + P.GRAIN * .35) * 2) / 2
    t = t + np.where(q[P.RED], 1.2, 0) + np.where(q[P.ENAMEL], 2.2, 0)  # czytelne na mosiądzu
    col = P.ramp(P.STONE, t)
    for m in (P.RED, P.BRASS, P.ENAMEL):
        col[q[m]] = P.ramp(P.LADDER[m], t)[q[m]]
    a = q["a"]
    ink = np.clip(nd.gaussian_filter(nd.binary_dilation(a > .4, iterations=1).astype(float), .5) * 1.3, 0, 1)
    al = np.maximum(a, ink)
    col = col * a[..., None] + P.STONE[0] * (1 - a[..., None])
    return Image.fromarray(np.dstack([col, al * 255]).clip(0, 255).astype(np.uint8), "RGBA").crop(crop)


def arcs(P, n):
    a = P.load(n, "a", (0, 0, P.W, P.H))
    return np.clip(P.down(a[..., 0] * a[..., 3] / 255 / 255), 0, 1)


def fx(P, a):
    glow = np.clip(nd.gaussian_filter(a, 4) * 1.5 + nd.gaussian_filter(a, 13) * 1.5, 0, .55)
    glow = np.rint(glow * 16) / 16
    k = np.clip(a * 1.5, 0, 1)
    al = k + glow * (1 - k)
    rgb = P.ramp(P.VOLT, 3.2 + a * 3.4) * k[..., None] + P.VOLT[3] * (glow * (1 - k))[..., None]
    out = np.dstack([rgb / np.maximum(al, .001)[..., None], al * 255])
    out[al < .025] = 0
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def liquid(P, h, w, k, n, seed, horiz=False):
    """Ektoplazma: dwie warstwy mgły płynące z różną prędkością, zapętlone po n klatkach; wynik 0..1."""
    per = w if horiz else h
    f = (.5, 1.9) if horiz else (1.9, .6)  # pasma wzdłuż przepływu
    a = P.noise((5 * f[0], 5 * f[1]), seed, (h, w), True) * .6 + P.noise((11 * f[0], 11 * f[1]), seed + 1, (h, w), True) * .7
    b = P.noise((3.2 * f[0], 3.2 * f[1]), seed + 2, (h, w), True)
    ax = 1 if horiz else 0
    s = -1 if not horiz else 1
    a = nd.shift(a, [0, s * per * k / n] if horiz else [s * per * k / n, 0], order=1, mode="grid-wrap")
    wob = np.sin(2 * np.pi * (np.arange(per) / per * 2 + k / n)) * 4
    b = np.take_along_axis(b, ((np.arange(b.shape[1 - ax]) + wob[:, None]).astype(int) % b.shape[1 - ax]) if ax == 0 else
                           ((np.arange(h)[:, None] + wob[None, :]).astype(int) % h), 1 - ax)
    b = nd.shift(b, [0, s * per * 2 * k / n] if horiz else [s * per * 2 * k / n, 0], order=1, mode="grid-wrap")
    return np.clip(.5 + .2 * a + .13 * b, 0, 1)


def tank_frames(P, q):
    x0, y0, x1, y1 = TANK
    c = (slice(y0, y1), slice(x0, x1))
    h, w = y1 - y0, x1 - x0
    side = np.clip((np.arange(x0, x1) + .5 - TX) / 27.5, -1, 1)[None].repeat(h, 0)
    mask = np.clip(q["ecto"][c] * 1.02, 0, 1)
    out, em = [], []
    R = np.random.default_rng(8)
    bub = [(R.uniform(-.72, .72), R.uniform(0, 1), R.uniform(1.3, 3.4), R.integers(1, 3)) for _ in range(13)]
    Y, X = np.mgrid[0:h, 0:w]
    for k in range(TF):
        v = liquid(P, h, w, k, TF, 20)
        t = 1.2 + 5.0 * v * np.sqrt(1 - .86 * side ** 2) + 1.0 * (Y / h - .5)
        t = t + 1.3 * np.exp(-((v - .6) / .05) ** 2)  # jaśniejsze smugi
        for bx, ph, r, sp in bub:
            y = h * (1 - (ph + sp * k / TF) % 1)
            x = w / 2 + bx * 25 + 2.2 * np.sin(2 * np.pi * (2 * y / h + ph))
            d = np.hypot(X - x, Y - y)
            t = np.where(d < r + .8, np.where(d > r - .7, t + 1.9, t - .8), t)
            t = np.where(np.hypot(X - x + r * .4, Y - y + r * .4) < .8, 8, t)
        col = P.ramp(P.ECT, np.rint(t * 2) / 2)
        g = np.clip(q["glass"][c] / 9, 0, 1)[..., None]
        col = col * (1 - g * .8) + np.array([214, 244, 220]) * g * .8
        out.append(Image.fromarray(np.dstack([col, mask * 255]).clip(0, 255).astype(np.uint8), "RGBA"))
        em.append(t)
    return out


def surface(P):
    """Lustro cieczy: elipsa z jasnym brzegiem, faluje; środek = poziom."""
    w, h, o = 60, 18, []
    Y, X = np.mgrid[0:h, 0:w]
    for k in range(TF):
        p = 2 * np.pi * k / TF
        cy = 9 + 1.1 * np.sin(X / 60 * 2 * np.pi + p) + .6 * np.sin(X / 60 * 4 * np.pi - p)
        d = np.hypot((X - 29.7) / 27.2, (Y - cy) / 5.0)
        t = 4.2 + 2.6 * np.clip((d - .62) / .3, 0, 1) + .9 * np.sin(X / 6. + p)
        col = P.ramp(P.ECT, np.rint(t * 2) / 2)
        a = np.clip((1.03 - d) / .07, 0, 1)
        o.append(Image.fromarray(np.dstack([col, a * 255]).clip(0, 255).astype(np.uint8), "RGBA"))
    return o


def pipe_frames(P, q):
    x0, y0, x1, y1 = PIPE
    c = (slice(y0, y1), slice(x0, x1))
    m = np.clip(q["ecto"][c], 0, 1)
    s = np.clip((np.arange(y0, y1) + .5 - 829) / 6.4, -1, 1)[:, None]
    o = []
    for k in range(PF):
        v = liquid(P, y1 - y0, x1 - x0, k, PF, 50, True)
        flow = .5 + .5 * np.sin(2 * np.pi * (np.arange(x0, x1) / 65. - k / PF))[None]
        t = 1.2 + (3.2 * v + 2.4 * flow) * np.sqrt(1 - .8 * s ** 2) + np.exp(-((s + .5) / .16) ** 2) * 1.6
        o.append(Image.fromarray(np.dstack([P.ramp(P.ECT, np.rint(t * 2) / 2), m * 255]).clip(0, 255).astype(np.uint8), "RGBA"))
    return o


def lamp(P):
    Y, X = np.mgrid[0:28, 0:28]
    d = np.hypot(X - 13.5, Y - 13.5)
    glow = np.rint(np.clip(1 - d / 13.5, 0, 1) ** 2 * .62 * 14) / 14
    b = np.clip(4.9 - d, 0, 1)
    t = 6.0 - d * .75 + 2.0 * np.exp(-((X - 12) ** 2 + (Y - 12) ** 2) / 2.2)
    col = np.where(d[..., None] < 1.6, [255, 214, 196], P.ramp(P.REDS, t))
    al = b + glow * (1 - b)
    rgb = (col * b[..., None] + np.array([214, 38, 34]) * (glow * (1 - b))[..., None]) / np.maximum(al, .01)[..., None]
    return Image.fromarray(np.dstack([rgb, al * 255]).clip(0, 255).astype(np.uint8), "RGBA")


def niche(P, img):
    """Komora zapalona: prąd na elektrodzie i ramie, jasne wnętrze (wzór: środkowa komora, x = 259)."""
    x0, y0 = 259 - 58, 812 + 10
    X, Y = np.meshgrid(np.arange(P.W), np.arange(P.H))
    ins = (np.abs(X - 259) < 24) & (Y < 937) & ((Y > 878) | (np.hypot(X - 259, Y - 878) < 24))
    ins = nd.gaussian_filter(ins.astype(float), .7)
    r = np.hypot((X - 259) / 26., (Y - 900) / 42.)
    t = np.rint((2.7 - 1.7 * np.clip(r, 0, 1) + P.GRAIN * .14) * 4) / 4
    B = img * (1 - ins[..., None]) + P.ramp(P.VOLT, t) * ins[..., None]
    edge = np.clip(ins - nd.grey_erosion(ins, 5), 0, 1)
    B = P.light(B, None, edge * .55 + ins * .05, P.VOLT[4], 1.0)
    B = B * (1 - edge[..., None] * .8) + P.VOLT[5] * edge[..., None] * .8
    f = np.clip((58 - np.abs(X - 259)) / 16, 0, 1) * np.clip((Y - y0) / 8, 0, 1) * np.clip((y0 + 188 - Y) / 30, 0, 1)
    B = img + (B - img) * f[..., None]
    return P.over(img, B).crop((x0, y0, x0 + 116, y0 + 188))


def comp(base, *lay):
    o = base.convert("RGBA")
    for im, at, a in lay:
        if a < 1:
            im = im.copy()
            im.putalpha(im.getchannel("A").point(lambda v, a=a: round(v * a)))
        o.alpha_composite(im, at)
    return o


def run(P, q, img):
    W, H, CUT = P.W, P.H, P.CUT
    Y, X = np.mgrid[0:H, 0:W]
    base = P.u8(img)
    P.save(base.crop((0, 0, W, CUT)), "frame")
    P.save(base.crop((0, CUT, W, H)), "altar")
    P.save(P.u8(np.roll(P.FILL, -((H - 956) % 120), 0)), "fill")
    # nad wskazówkami: tabliczka czasu, obudowa wajchy, obejmy zbiorników
    m = np.zeros((H, W))
    m[(np.abs(X - 259) < 102) & (np.abs(Y - 643) < 39) & (np.abs(X - 259) + np.abs(Y - 643) < 129)] = 1
    m[(np.abs(np.abs(X - 259) - 107) < 6.5) & (np.abs(Y - 643) < 17)] = 1
    m[q[P.BRASS] & (np.abs(Y - 703) < 5) & ((X < 79) | (X > 440))] = 1
    m = nd.gaussian_filter(nd.binary_closing(m > 0).astype(float), .45)
    m = np.maximum(m, nd.gaussian_filter(P.LEVER.astype(float), .5))
    cov = np.dstack([img, m * 255])[:CUT]
    cov[cov[..., 3] < 8] = 0
    P.save(Image.fromarray(cov.clip(0, 255).astype(np.uint8), "RGBA"), "cover")
    # --- prąd: szczelina okna, kule i toroidy cewek, iskiernik, halo
    V = P.VOLT[4]
    slot = np.clip(q["volt"], 0, 1)
    coil = np.zeros((H, W))
    for cx in (64, W - 64):
        coil += np.exp(-(((X - cx) / 9.) ** 2 + ((Y - 52) / 8.) ** 2)) * .6 + np.exp(-(((X - cx) / 34.) ** 2 + ((Y - 73) / 9.) ** 2)) * .34
    coil += np.exp(-(((X - 259) / 10.) ** 2 + ((Y - 15) / 9.) ** 2)) * .6 + np.exp(-((np.hypot(X - 259, Y - 126) - 63) / 4.) ** 2) * .3 * (Y < 170)

    def lit(slot_k, coil_k, wide=1.0):
        B = P.light(img, None, slot * slot_k * .8 + coil * coil_k, V, wide)
        k = np.clip(slot * (.35 + slot_k), 0, 1)[..., None] if slot_k else 0
        return B * (1 - k) + P.ramp(P.VOLT, np.full((H, W), 1.2 + 3.6 * slot_k)) * k
    P.save(P.over(img, lit(.55, 1.0)).crop((0, 0, W, CUT)), "light")
    P.save(P.over(img, lit(1.0, 1.5, 1.7)).crop((0, 0, W, CUT)), "win")
    # --- ektoplazma: poświata zbiorników i kolektora
    ec = np.clip(q["ecto"], 0, 1)
    E = ec * np.where(Y < CUT, .5, .55)
    B = P.light(img, None, E, P.ECT[5], .8, (6, 20))
    dead = ec[..., None]
    B = B * (1 - dead) + img * dead
    glow = P.over(img, B)
    P.save(glow.crop((0, 0, W, CUT)), "ecto_light")
    P.save(glow.crop((0, CUT, W, H)), "altar_ecto")
    tank, surf, pipe = tank_frames(P, q), surface(P), pipe_frames(P, q)
    P.save(sheet(tank), "tank")
    P.save(sheet(surf), "surface")
    big = Image.new("RGBA", (W, 18 * PF))
    for i, f in enumerate(pipe):
        big.paste(f, (0, 18 * i))
    P.save(big, "pipe")
    P.save(lamp(P), "lamp")
    nic = niche(P, img)
    P.save(nic, "niche")
    # --- taśmy
    D = P.D
    for s, box in zip("lr", GEAR):
        fr = [base.crop(box)]
        pad = (max(0, box[0] - 24), box[1] - 24, min(W, box[2] + 24), box[3] + 24)
        for k in range(1, D["GEARS"]):
            qk = P.shade(f"w{k}", pad)
            full = img.copy()
            full[pad[1]:pad[3], pad[0]:pad[2]] = P.paint(qk, P.BARE[pad[1]:pad[3], pad[0]:pad[2]], pad)
            full = P.lever_back(full) if s == "r" else full
            fr.append(P.u8(full[box[1]:box[3], box[0]:box[2]]))
        P.save(sheet(fr), f"gears_{s}")
    AB, CB, SB = (40, 0, 480, 100), (4, 28, 124, 104), (88, 222, 430, 590)
    big = [fx(P, arcs(P, f"a{k}")).crop(AB) for k in range(D["ARC"])]
    cor = [fx(P, arcs(P, f"c{k}")).crop(CB) for k in range(D["ARC"])]
    sl = [fx(P, arcs(P, f"s{k}")).crop(SB) for k in range(D["ARC"])]
    P.save(sheet(big), "arc", 160)
    P.save(sheet(cor), "corona", 160)
    P.save(sheet(sl), "slot", 160)
    h0, h1, nd_ = sprite(P, "h0", (239, 146, 279, 202)), sprite(P, "h1", (239, 144, 279, 206)), sprite(P, "h2", (40, 986, 60, 1018))
    P.save(h0, "hand_floor")
    P.save(h1, "hand_sec")
    P.save(nd_, "needle")
    # --- podgląd
    L = Image.open(P.OUT / "battle_a_light.png")
    prev = comp(base, (L, (0, 0), 1), (glow, (0, 0), 1), (tank[0].crop((0, 30, 60, 140)), (17, 663), 1), (surf[0], (17, 654), 1), (tank[4], (442, 633), 1),
                (pipe[0], (0, 820), 1), (nic, (64 - 58, 822), 1), (big[0], AB[:2], 1), (cor[1], CB[:2], 1), (cor[3], (W - 64 - 60, 28), 1), (h0, (239, 146), 1),
                *[(lamp(P), (round(259 + np.sin(a) * 234 - 13.5), round(405 - np.cos(a) * 234 - 13.5)), 1) for a in np.radians([66, 72, 78, 84, 96, 102, 246, 252, 258])])
    prev.save(P.WORK / "prev.png")
