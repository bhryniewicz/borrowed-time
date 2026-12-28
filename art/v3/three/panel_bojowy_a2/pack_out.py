"""Zapis kompletu: rama i ściana (bez ładunku), nakładki świateł, ektoplazma, duchy, zębatki, łuki, wskazówki, podgląd."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

TANK = (17, 633, 77, 773)  # okienko lewej bańki [x0, y0, x1, y1)
TX = 47
GEAR = [(34, 250, 98, 560), (421, 250, 485, 560)]
TF, GF = 8, 6
GHOST = (40, 50)
LAMP = 30


def sheet(fs):
    o = Image.new(fs[0].mode, (fs[0].width * len(fs), fs[0].height))
    for i, f in enumerate(fs):
        o.paste(f, (i * f.width, 0))
    return o


def rgba(col, a):
    return Image.fromarray(np.dstack([col, a * 255]).clip(0, 255).astype(np.uint8), "RGBA")


def sprite(P, n, crop):
    q = P.shade(n)
    t = q["t"] / np.maximum(q["a"], .01) + P.GRAIN * .4 + np.where(q[P.RED], 1.2, 0) + np.where(q[P.ENAMEL], 2.0, 0)
    t = np.rint(t * 1.4) / 1.4
    col = P.ramp(P.STONE, t)
    for m in (P.RED, P.ENAMEL):
        col[q[m]] = P.ramp(P.LADDER[m], t)[q[m]]
    a = q["a"]
    ink = np.clip(nd.gaussian_filter(nd.binary_dilation(a > .4, iterations=2).astype(float), .5) * 1.3, 0, 1)
    return rgba(col * a[..., None] + P.STONE[0] * (1 - a[..., None]), np.maximum(a, ink)).crop(crop)


def arcs(P, n):
    a = P.load(n, "a", (0, 0, P.W, P.H))
    return np.clip(P.down(a[..., 0] * a[..., 3] / 255 / 255), 0, 1)


def fx(P, a):
    glow = np.clip(nd.gaussian_filter(a, 4) * 1.5 + nd.gaussian_filter(a, 13) * 1.5, 0, .5)
    glow = np.rint(glow * 10) / 10
    k = np.clip(a * 1.6, 0, 1)
    al = k + glow * (1 - k)
    rgb = P.ramp(P.GLO, 3.6 + a * 3.2) * k[..., None] + P.GLO[3] * (glow * (1 - k))[..., None]
    out = np.dstack([rgb / np.maximum(al, .001)[..., None], al * 255])
    out[al < .04] = 0
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def tank_frames(P, q):
    """Ektoplazma w bańce: ciemna toń, jaśniejsza przy szkle z lewej, kilka szerokich smug idących w górę."""
    x0, y0, x1, y1 = TANK
    c = (slice(y0, y1), slice(x0, x1))
    h, w = y1 - y0, x1 - x0
    side = np.clip((np.arange(x0, x1) + .5 - TX) / 28, -1, 1)[None]
    mask = np.clip(q["ecto"][c] * 1.05, 0, 1)
    fog = P.noise((13, 6), 31, (h, w), True) * .7 + P.noise((26, 9), 32, (h, w), True) * .5
    out = []
    for k in range(TF):
        v = nd.shift(fog, (-h * k / TF, 0), order=1, mode="grid-wrap")
        t = 2.5 + .75 * v - 1.5 * side ** 2 - .5 * side
        g = np.clip(q["glass"][c] / 11, 0, 1)[..., None]
        col = P.ramp(P.ECT, np.rint(t * 1.6) / 1.6)
        out.append(rgba(col * (1 - g * .6) + P.ECT[7] * g * .6, mask))
    return out


def surface(P):
    """Lustro ektoplazmy: jedna falująca, jasna kreska."""
    w, h, o = 60, 18, []
    Y, X = np.mgrid[0:h, 0:w]
    for k in range(TF):
        p = 2 * np.pi * k / TF
        half = np.sqrt(np.clip(1 - ((X - 29.7) / 26.4) ** 2, 0, 1))
        cy = 8.5 + 1.6 * np.sin(X / 60 * 2 * np.pi + p)
        d = np.abs(Y - cy) / np.maximum(3.4 * half, .01)
        t = np.where(Y < cy, 6.2, 5.0)
        o.append(rgba(P.ramp(P.ECT, t), np.clip((1.05 - d) * 3, 0, 1) * (half > .06)))
    return o


def ghosts(P):
    """Duch ektoplazmy (rodzina ikony waluty): kaptur, dwa oczodoły, usta, falujący ogon; ×4, potem zmniejszony."""
    k, (w, h) = 4, GHOST
    out = []
    for f in range(GF):
        p = 2 * np.pi * f / GF
        im = Image.new("L", (w * k, h * k))
        d = ImageDraw.Draw(im)
        rows = np.arange(4, h - 4, .25)
        L, Rr = [], []
        for y in rows:
            u = (y - 4) / (h - 8)
            half = 11.5 * np.sqrt(np.clip(1 - ((u - .3) / .3) ** 2, 0, 1)) if u < .3 else 11.5 - 9.6 * ((u - .3) / .7) ** 1.7
            mid = w / 2 + 5.4 * max(0, u - .3) * np.sin(p - u * 5.5) + (7 * max(0, u - .55) ** 1.2)
            L.append((mid - half, y))
            Rr.append((mid + half, y))
        d.polygon([(x * k, y * k) for x, y in L + Rr[::-1]], fill=255)
        s = np.sin(p) * 1.2
        for sg in (-1, 1):  # rączki
            x = w / 2 + sg * 11
            d.ellipse([(x - 4.2) * k, (19 + s * sg) * k, (x + 4.2) * k, (27 + s * sg) * k], fill=255)
        a = np.asarray(im).astype(float) / 255
        eye = Image.new("L", im.size)
        e = ImageDraw.Draw(eye)
        for sg in (-1, 1):
            e.ellipse([(w / 2 + sg * 4.6 - 2.5) * k, 11.5 * k, (w / 2 + sg * 4.6 + 2.5) * k, 18.5 * k], fill=255)
        e.ellipse([(w / 2 - 1.8) * k, 21 * k, (w / 2 + 1.8) * k, 25.5 * k], fill=255)
        ey = np.asarray(eye).astype(float) / 255
        Y, X = np.mgrid[0:h * k, 0:w * k] / k
        t = 6.6 - (X - w / 2 + 6) * .11 - np.clip(Y - 20, 0, 99) * .055
        t = np.rint(t * 1.6) / 1.6
        edge = np.clip(a - nd.grey_erosion(a, 2 * k + 1), 0, 1)
        col = P.ramp(P.ECT, t) * (1 - ey[..., None]) + P.ECT[1] * ey[..., None]
        col = col * (1 - .45 * edge[..., None]) + P.ECT[2] * .45 * edge[..., None]
        fade = np.clip((h - 3 - Y) / 16, 0, 1) ** .7
        q = np.dstack([col * (a * fade)[..., None], a * fade]).reshape(h, k, w, k, 4).mean((1, 3))
        out.append(rgba(q[..., :3] / np.maximum(q[..., 3:], .01), q[..., 3]))
    return out


def lamp(P):
    c = LAMP / 2 - .5
    Y, X = np.mgrid[0:LAMP, 0:LAMP]
    d = np.hypot(X - c, Y - c)
    glow = np.rint(np.clip(1 - d / (LAMP / 2), 0, 1) ** 1.6 * .6 * 10) / 10
    b = np.clip(5.7 - d, 0, 1)
    t = np.rint((7.6 - np.hypot(X - c + 1.5, Y - c + 1.5) * .62) * 2) / 2
    al = b + glow * (1 - b)
    rgb = (P.ramp(P.ECT, t) * b[..., None] + P.ECT[5] * (glow * (1 - b))[..., None]) / np.maximum(al, .01)[..., None]
    return rgba(rgb, al)


def comp(base, *lay):
    o = base.convert("RGBA")
    for im, at in lay:
        o.alpha_composite(im, at)
    return o


def run(P, q, img):
    W, H, CUT = P.W, P.H, P.CUT
    Y, X = np.mgrid[0:H, 0:W]
    base = P.u8(img)
    P.save(base.crop((0, 0, W, CUT)), "frame")
    P.save(base.crop((0, CUT, W, H)), "altar")
    # nad wskazówkami i lampkami: okienko czasu i obudowa wajchy
    m = ((np.abs(X - 259) < 101) & (np.abs(Y - 643) < 39) & (np.abs(X - 259) + np.abs(Y - 643) < 128)).astype(float)
    m = np.maximum(nd.gaussian_filter(m, .45), nd.gaussian_filter(P.LEVER.astype(float), .5))
    cov = np.dstack([img, m * 255])[:CUT]
    cov[cov[..., 3] < 8] = 0
    P.save(Image.fromarray(cov.clip(0, 255).astype(np.uint8), "RGBA"), "cover")
    # --- światło: szczelina okna i kule izolatorów
    slot = np.clip(q["volt"], 0, 1)
    ball = sum(np.exp(-(((X - cx) / 9.) ** 2 + ((Y - 60) / 9.) ** 2)) for cx in (84, W - 84)) * .5

    def lit(k0, k1, wide=1.0):
        B = P.light(img, None, slot * k0 * .8 + ball * k1, P.GLO[4], wide)
        k = np.clip(slot * (.35 + k0), 0, 1)[..., None]
        return B * (1 - k) + P.ramp(P.GLO, np.full((H, W), 1.2 + 3.4 * k0)) * k
    P.save(P.over(img, lit(.55, .7)).crop((0, 0, W, CUT)), "light")
    P.save(P.over(img, lit(1.0, 1.4, 1.7)).crop((0, 0, W, CUT)), "win")
    ec = np.clip(q["ecto"], 0, 1)
    B = P.light(img, None, ec * .5, P.ECT[5], .8, (6, 20))
    B = B * (1 - ec[..., None]) + img * ec[..., None]
    glow = P.over(img, B)
    P.save(glow.crop((0, 0, W, CUT)), "ecto_light")
    P.save(glow.crop((0, CUT, W, H)), "altar_ecto")
    tank, surf, gh, la = tank_frames(P, q), surface(P), ghosts(P), lamp(P)
    P.save(sheet(tank), "tank")
    P.save(sheet(surf), "surface")
    P.save(sheet(gh), "ghost")
    P.save(la, "lamp")
    for s, box in zip("lr", GEAR):
        fr = [base.crop(box)]
        pad = (max(0, box[0] - 24), box[1] - 24, min(W, box[2] + 24), box[3] + 24)
        for k in range(1, P.D["GEARS"]):
            full = img.copy()
            c = (slice(pad[1], pad[3]), slice(pad[0], pad[2]))
            new = P.paint(P.shade(f"w{k}", pad), P.BARE[c], pad)
            live = (np.hypot(X - 259, Y - 405) < 210)[c] & (np.abs(X - 259) > 170)[c]  # rusza się tylko to za szkłem
            full[c][live] = new[live]
            full = P.lever_back(full) if s == "r" else full
            fr.append(P.u8(full[box[1]:box[3], box[0]:box[2]]))
        P.save(sheet(fr), f"gears_{s}")
    AB, SB = (40, 0, 480, 100), (88, 222, 430, 590)
    big = [fx(P, arcs(P, f"a{k}")).crop(AB) for k in range(P.D["ARC"])]
    P.save(sheet(big), "arc", 160)
    P.save(sheet([fx(P, arcs(P, f"s{k}")).crop(SB) for k in range(P.D["ARC"])]), "slot", 160)
    h0, h1 = sprite(P, "h0", (239, 146, 279, 202)), sprite(P, "h1", (239, 144, 279, 206))
    P.save(h0, "hand_floor")
    P.save(h1, "hand_sec")
    prev = comp(base, (Image.open(P.OUT / "battle_a_light.png"), (0, 0)), (glow, (0, 0)), (tank[0].crop((0, 30, 60, 140)), (17, 663)),
                (surf[0], (17, 654)), (tank[4], (442, 633)), (gh[0], (27, 690)), (gh[2], (24, 650)), (gh[3], (450, 700)), (big[0], AB[:2]), (h0, (239, 146)),
                *[(la, (round(259 + np.sin(a) * 233 - LAMP / 2 + .5), round(405 - np.cos(a) * 233 - LAMP / 2 + .5))) for a in np.radians([71.3, 78.7, 101.3, 251.3, 258.7])])
    prev.save(P.WORK / "prev.png")
