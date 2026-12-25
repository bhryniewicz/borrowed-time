#!/usr/bin/env python3
"""python3 pack.py <katalog rendera> [katalog podglądu] -> assets/sprites/v3/roj/trap_v3_mist_compressor{,_idle,_work}.png

Kopia ../anim_trap_mist_compressor/pack.py: te same kształty i ruch, inne rampy – mosiądz -> cyna, proporzec -> bordo,
żar bez złota (decyzja autora z 25.12.2026). Zieleń = mgła/ektoplazma; niebieskiego brak, bo maszyna nie ma prądu.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 120, 8


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


# jasna cyna: tony między ash-light a bone (paleta nie ma jaśniejszej szarości), odbarwione do chłodnej szarości
def tin(t):
    c = mix("ash-light", "bone", t)
    return c.mean() + (c - c.mean()) * .35 + np.array([-2, -1, 3])


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
RAMP = {"iron": IRON[:-1], "pipe": IRON, "plate": IRON[1:], "boiler": IRON, "funnel": IRON, "rivet": IRON[4:],
        "stone": [C["void-deep"], C["iron-shadow"], C["pause-stripe"], C["void-2"], C["wall-seam"], C["panel"]],
        "void": [C["void-deep"]] * 2 + [C["iron-shadow"]], "throat": [C["ink"], C["void-deep"], C["iron-shadow"], C["void"]],
        "blade": IRON[4:] + [mix("ash-light", "flesh-dark", .5)],
        "tin": [C["void"], C["panel"], C["ash-light"], tin(.14), tin(.28), tin(.42)],
        "bezel": [C["void"], C["wall-seam"], C["panel"], C["ash-light"], tin(.08), tin(.18)],   # obręcz manometru ciemniejsza od tarczy
        "banner": [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .3), mix("scab-dark", "scab", .55), mix("scab-dark", "scab", .8)]}
RAMP["rim"] = IRON[2:] + [mix("ash-light", "flesh-dark", .4)]
RAMP["dial"] = RAMP["ember"] = RAMP["glass"] = RAMP["iron"]


def noise(seed, *sig):
    r = np.random.default_rng(seed)
    a = sum(nd.gaussian_filter(r.standard_normal((N, N)), s) * np.max(np.atleast_1d(s)) * w for s, w in sig)
    return a / a.std()


def shift(a, dx, dy, fill=0):
    return nd.shift(a, (dy, dx), order=0, cval=fill)


def load(raw, i):
    im = np.asarray(Image.open(raw / f"id_{i}.png").convert("RGBA")).astype(int)
    lt = np.asarray(Image.open(raw / f"lit_{i}.png").convert("RGBA")).astype(float)
    cell = lambda a: a.reshape(N, S, N, S, -1).swapaxes(1, 2).reshape(N, N, S * S, -1)
    im, lt = cell(im), cell(lt)
    ids = np.where(im[..., 3] > 200, im[..., 0], 0)
    part, z, lit = np.zeros((N, N), int), np.full((N, N), 200.), np.zeros((N, N, 3))
    for y in range(N):
        for x in range(N):
            v, c = np.unique(ids[y, x], return_counts=True)
            p = v[c.argmax()]
            if p == 0 and c.max() < S * S * .55 and len(v) > 1:
                p = v[1:][c[1:].argmax()]
            part[y, x] = p
            if p:
                m = ids[y, x] == p
                z[y, x] = ((im[y, x, m, 1] + im[y, x, m, 2] / 255) * 120 / 255).mean()
                lit[y, x] = lt[y, x, m, :3].mean(0) / 255
    return part, z, lit


def box(m):
    ys, xs = np.nonzero(m)
    return xs.min(), xs.max() + 1, ys.min(), ys.max() + 1


def add_light(rgb, m, col, k):
    return np.where(m[..., None], rgb + (C[col] - rgb) * np.clip(k, 0, 1)[..., None], rgb)


def warp(a, dx, dy):
    """Próbkowanie przesuniętej mapy (bez interpolacji; zero = oryginał)."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    return nd.map_coordinates(a, [yy + dy, xx + dx], order=0, mode="nearest")


def mist(mouth, ph, seed=5):
    """Mgła zasysana pasmami: kłęby jadą po czterech torach do gardzieli; ph 0..1 = pełna pętla."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    mx, my = mouth
    rnd = np.random.default_rng(seed)
    d = np.zeros((N, N))
    for n, (ax, ay, cx, cy, w, k) in enumerate(((44, 7, 16, 7, 6, 40), (25, 9, 9, 16, 9, 48), (11, 19, 7, 28, 7.5, 40), (10, 62, 6, 44, 5.5, 32))):
        size, jx, jy = rnd.uniform(.7, 1.1, k), rnd.uniform(-1, 1, k), rnd.uniform(-1, 1, k)
        for q in range(k):
            t = (q / k + ph) % 1
            s = t ** 1.45                                              # przyspiesza przy leju
            px = (1 - s) ** 2 * ax + 2 * s * (1 - s) * cx + s * s * mx
            py = (1 - s) ** 2 * ay + 2 * s * (1 - s) * cy + s * s * my
            band = .5 + .5 * np.cos(2 * np.pi * (2 * q / k + n * .37))     # dwa pasma na torze, niesione z kłębami
            r = w * (1 - .55 * s) * size[q] * min(1, .12 + t * 4) * (.42 + .68 * band)
            j = (1 - s) * 2.6
            px, py = px + jx[q] * j, py + jy[q] * j
            puff = np.clip(1 - np.hypot(xx - px, yy - py) / r, 0, 1) ** .8
            puff = puff * (.5 + .62 * s) * (.6 + .5 * band) * (1 - .05 * np.clip((xx - px) + (yy - py), -4, 6))
            d = np.maximum(d, puff)
    return d


def bubbles(ph, count, seed):
    """Bąble kolby: (u, wysokość 0..1 od dna, promień); każdy kończy pętlę tam, gdzie zaczął."""
    r = np.random.default_rng(seed)
    for n in range(count):
        yield r.uniform(-.62, .62), (n / count + r.uniform(0, .1) + ph * (1 + n % 2)) % 1, 1.0 + (n % 2) * .5


def valve(rgb, al, k):
    """Dwa krótkie syki pary z zaworu na szczycie kolby po uderzeniu (k = klatki od uderzenia)."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    d = np.zeros((N, N))
    for a in (-1, 1):
        for m in range(4):
            px, py = 100 + a * (5 + k * 2.2 + m * (1.5 + k * .5)), 14 - m * (.7 + k * .5) - k * 1.2
            d = np.maximum(d, (1.05 - .25 * k) * np.clip(1 - np.hypot(xx - px, yy - py) / (1.6 + m * .55 + k * .5), 0, 1) ** .6)
    paint(rgb, al, d, al == 0)


def paint(rgb, al, m, ok, thin=1.0):
    thin = np.broadcast_to(thin, (N, N))
    for th, col, a in ((.12, C["grace-dark"] * .8, .45), (.27, C["grace-dark"], .7), (.45, mix("grace-dark", "grace", .6), .85),
                       (.66, C["grace"], .95), (.95, mix("grace", "bone", .5), 1)):
        q = (m > th) & ok
        a = a * thin
        na_ = a + al * (1 - a)
        rgb[q] = ((col * a[..., None] + rgb * (al * (1 - a))[..., None]) / np.maximum(na_, 1e-6)[..., None])[q]
        al[q] = na_[q]


def draw(raw, shot, i, names, ph=0., fill=.62, needle=-65., hot=0.):
    """Jedna klatka maszyny (bez mgły). i: 0 spoczynek / 1 praca."""
    part, z, lit = load(raw, shot)
    w = 2 * np.pi * ph
    wave = lambda a, b: np.sin(w * a + b) - np.sin(b)                   # zero w fazie 0, zapętlone
    mat = np.array([""] + names[1:], dtype=object)[part]
    on = part > 0
    big, fine = noise(3, (2.2, 1), (5, 1)), noise(8, (.8, 1))
    ao = np.clip((z - nd.minimum_filter(nd.gaussian_filter(z, .8), 7) - 3) / 16, 0, 1) * on
    lum = lit[..., 0] * (1 - .55 * ao) + big * .035 + fine * .025
    rgb = np.zeros((N, N, 3))
    for k, r in RAMP.items():
        m = mat == k
        q = np.clip(lum * len(r) * .92, 0, len(r) - 1).astype(int)
        rgb[m] = np.array(r)[q][m]
    # zacieki i rdza na kotle
    b = mat == "boiler"
    streak = nd.gaussian_filter1d(np.random.default_rng(4).standard_normal((N, N)), 5, axis=0) * 3 + big * .4
    rgb = add_light(rgb, b & (streak > 1.3), "scab", np.full((N, N), .28))
    rgb = add_light(rgb, b & (streak < -1.5), "void-deep", np.full((N, N), .4))
    solid = on & ~np.isin(mat, ["glass", "dial", "ember"])
    # brzeg od światła: z góry albo z lewej jest tło lub dalsza część
    far = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        far |= (shift(z, dx, dy, 200) - z > 5)
    edge = far & solid & (lum > .30) & ~np.isin(mat, ["throat", "void", "banner", "tin", "bezel"])
    rgb = add_light(rgb, edge, "flesh-dark", np.clip(lum * .62, .12, .42))
    rgb[far & (mat == "tin") & (lum > .5)] = tin(.62)                   # blik cyny, jaśniejszy niż brzeg żelaza
    rgb[far & (mat == "bezel") & (lum > .5)] = tin(.42)
    # blaski: kolba (zielony) i palenisko (czerwony), schodkami
    st = lambda a, k: np.floor(np.clip(a * k, 0, 1) * 5) / 5
    rgb = add_light(rgb, solid & (mat != "banner"), "grace-dark", st(lit[..., 1] + big * .03, .75) * .42)
    rgb = add_light(rgb, solid, "blood", st(lit[..., 2] * .8 + (big + fine) * .035 * (lit[..., 2] > .05), .62) * .4)

    # --- szkło kolby
    g = mat == "glass"
    x0, x1, y0, y1 = box(g)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    u = (xx - (x0 + x1 - 1) / 2) / ((x1 - x0) / 2)
    v = (yy - y0) / (y1 - y0)
    level = fill + noise(21 + i, (2, 1))[60][:, None].T * .025 + (.022 + .012 * i) * wave(1, u * 2.6)
    f = noise(31 + i * 7, (1.3, .6), (2.6, 1)) + noise(12, (4, 1)) * .4
    f = warp(f, np.rint((1.7 + i) * wave(1, yy / 4.2)), np.rint((1.3 + 1.6 * i) * wave(1, xx / 3.1 + 1)))
    dens = f * .42 + .62 + .22 * hot * i - np.abs(u) * .75 - (v < level) * 1.0
    glass = np.where((v < level)[..., None], mix("iron-shadow", "grace-dark", .22), mix("iron-shadow", "grace-dark", .6))
    for th, col in ((.22, C["grace-dark"]), (.55, mix("grace-dark", "grace", .55)), (.85, C["grace"]), (1.22, mix("grace", "bone", .45))):
        glass = np.where((dens > th)[..., None], col, glass)
    surf = (v >= level) & (shift(v, 0, 1, -1) < level)
    glass = np.where((surf & (np.abs(u) < .85))[..., None], C["grace"], glass)
    for bu, bh, br in bubbles(ph, 5, 80) if i else ((-.35, ph, 1.6), (.3, ph * 1.5 - .5, 1.0), (.05, ph * 1.3 - .15, 1.0)):
        if not .02 < bh < .97:
            continue
        px, py = (x0 + x1 - 1) / 2 + bu * (x1 - x0) / 2, y1 - 2 - bh * (1 - fill) * (y1 - y0)
        q = np.hypot(xx - px, yy - py)
        glass = np.where(((q < br + .7) & (v > level))[..., None], mix("iron-shadow", "grace-dark", .45), glass)
        glass = np.where(((q < br) & (v > level))[..., None], mix("grace", "bone", .6), glass)
    glass = np.where((np.abs(u) > .84)[..., None], glass * .55 + C["void-deep"] * .45, glass)
    hl = (np.abs(u + .62) < .09) & (((v > .05) & (v < .38)) | ((v > .42) & (v < .47)))
    glass = np.where(hl[..., None], glass * .35 + C["bone-shade"] * .65, glass)
    rgb = np.where(g[..., None], glass, rgb)

    # --- tarcza manometru
    d = mat == "dial"
    x0, x1, y0, y1 = box(d)
    cx, cy, rr = (x0 + x1 - 1) / 2, (y0 + y1 - 1) / 2, (x1 - x0) / 2
    dx, dy = xx - cx, yy - cy
    dist, ang = np.hypot(dx, dy), np.degrees(np.arctan2(dx, -dy))
    face = np.where((dx + dy > rr * .7)[..., None], C["flesh"], C["bone-shade"])
    ring = (dist > rr * .62) & (dist < rr * .95)
    face = np.where((ring & (ang > 55) & (ang < 130))[..., None], C["blood"], face)
    for a in (-120, -80, -40, 0, 40):
        tx, ty = np.rint(cx + np.sin(np.radians(a)) * rr * .74), np.rint(cy - np.cos(np.radians(a)) * rr * .74)
        face = np.where(((np.abs(xx - tx) < .5) & (np.abs(yy - ty) < .5))[..., None], C["scab-dark"], face)
    na = np.radians(needle)
    for t in np.linspace(0, .74, 24):
        px, py = np.rint(cx + np.sin(na) * rr * t), np.rint(cy - np.cos(na) * rr * t)
        face = np.where(((xx == px) & (yy == py))[..., None], C["void-deep"], face)
    face = np.where((dist < 1.3)[..., None], C["scab-dark"], face)
    rgb = np.where(d[..., None], face, rgb)

    # --- żar
    e = mat == "ember"
    x0, x1, y0, y1 = box(e)
    heat = 1 - np.abs((xx - (x0 + x1 - 1) / 2) / (x1 - x0)) * 1.2 - (y1 - yy) / (y1 - y0) * .62 + warp(noise(41 + i, (1.1, 1)), np.rint(1.4 * wave(1, yy / 2)), np.rint(1.6 * wave(1, xx / 2.3))) * .16 + (.24 if i else 0) + .13 * hot
    em = np.broadcast_to(C["scab-deep"], (N, N, 3))
    for th, col in ((.12, C["scab"]), (.32, C["blood"]), (.52, C["alarm"]), (.86, mix("alarm", "bone", .35))):
        em = np.where((heat > th)[..., None], col, em)
    rgb = np.where(e[..., None], em, rgb)

    # --- znak na proporcu
    p = mat == "banner"
    x0, x1, y0, y1 = box(p) if p.any() else (0, 0, 0, 0)
    bx = (x0 + x1 - 1) // 2
    cross = p & (((xx == bx) & (yy > y0 + 3) & (yy < y0 + 13)) | ((np.abs(xx - bx) < 2.5) & (yy == y0 + 6)))
    rgb = np.where(cross[..., None], mix("scab", "flesh", .45), rgb)

    # --- kontury: na dalszej z części
    ln = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ln |= on & (shift(part, dx, dy) > 0) & (shift(part, dx, dy) != part) & (z - shift(z, dx, dy, 200) > 2.4)
    ln |= (mat == "stone") & (shift(part, -1, 0) != part) & (shift(mat == "stone", -1, 0) > 0)
    ln &= ~np.isin(mat, ["dial", "ember"])
    rgb = np.where(ln[..., None], C["void-deep"], rgb)
    al = on.astype(float)
    ol = nd.binary_dilation(on) & ~on
    rgb[ol], al[ol] = C["void-deep"], 1

    return rgb, al, part, mat, z


def pennant(full, bare, ph, amp):
    """Proporzec faluje wierszami: przesunięcie rośnie ku dołowi; pod spodem render bez proporca."""
    rgb, al, part, mat, _ = full
    fg = nd.binary_dilation(mat == "banner")
    ys = np.nonzero((mat == "banner").any(1))[0]
    out, oa = np.where(fg[..., None], bare[0], rgb), np.where(fg, bare[1], al)
    for y in range(N):
        t = np.clip((y - ys[0] - 3) / (ys[-1] - ys[0] - 3), 0, 1)
        dx = int(np.rint(amp * t * (np.sin(2 * np.pi * ph - t * 2.2) - np.sin(-t * 2.2))))
        xs = np.nonzero(fg[y])[0]
        out[y, xs + dx], oa[y, xs + dx] = rgb[y, xs], al[y, xs]
    return out, oa


def strip(raw, names, i):
    frames = FRAMES[i]
    cnt = len(frames)
    blades = [k for k, m in enumerate(names) if m == "blade"]
    base = draw(raw, f"{'iw'[i]}0", i, names, 0, *frames[0])
    bare = draw(raw, f"{'iw'[i]}_nb", i, names, 0, *frames[0])
    fan = [draw(raw, f"{'iw'[i]}{j}", i, names) for j in range(4 if i else cnt)]
    rot = np.zeros((N, N), bool)
    for f in fan:
        rot |= np.isin(f[2], [*blades, blades[-1] + 1])                  # łopaty i piasta
    mouth = nd.binary_fill_holes(rot | (base[3] == "throat"))
    rot = mouth & np.isin(base[3], ["throat", "blade", "tin"]) & np.all([np.isin(f[3], ["throat", "blade", "tin"]) for f in fan], 0)
    hub = nd.center_of_mass(mouth)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    out, masks = [], []
    for j, args in enumerate(frames):
        ph = j / cnt
        now = draw(raw, f"{'iw'[i]}0", i, names, ph, *args)
        rgb, al = pennant(base, bare, ph, 1.3 + .5 * i)
        win = np.isin(base[3], ["glass", "dial", "ember"])
        rgb[win] = now[0][win]
        if not i:
            rgb[rot] = fan[j][0][rot]
        else:                                                           # 45° na klatkę: smuga + jedna cynowa łopata
            blur = np.mean([f[0] for f in fan], 0)
            sharp = fan[3 * j % 4][0]
            rgb[rot] = (blur * .62 + sharp * .38)[rot]
            # mgła wchodzi ZA cynową łopatę i piastę, więc obrót zostaje czytelny
            m = mist((hub[1] + 1, hub[0]), ph)
            ok = (base[1] == 0) | rot | (base[2] == 0) | ((base[3] == "rim") & (xx < hub[1]) & (m > .72))
            paint(rgb, al, m, ok, np.where(rot, .5, 1))
            for back, a in ((2, .25), (1, .5), (0, 1)):                 # ślad co 15°
                n = (3 * j - back) % 24
                f = fan[n % 4]
                m = rot & (f[2] == blades[n // 4])
                tone = np.clip(f[0].mean(-1) / 80, .75, 1.3)[..., None] * tin(.75)
                rgb[m] = (tone * a + rgb * (1 - a))[m]
            hubm = rot & (fan[0][2] == blades[-1] + 1)
            rgb[hubm] = fan[0][0][hubm]
            if j >= HIT:
                valve(rgb, al, j - HIT)
        px = np.dstack([np.clip(rgb, 0, 255), al * 255]).round().astype(np.uint8)
        px[al == 0] = 0
        out.append(px)
    return out


HIT = 5
#            poziom mgły w kolbie (0 = pełna), wskazówka, żar
FRAMES = ([(.62, -65, 0), (.61, -65, .5), (.595, -57, .9), (.59, -50, 1), (.60, -57, .6), (.61, -65, .2)],
          [(.62, -62, 0), (.54, -40, .1), (.45, -14, .3), (.35, 14, .5), (.25, 44, .8), (.13, 86, 1.3), (.27, 40, .8), (.46, -20, .3)])

if __name__ == "__main__":
    raw = Path(sys.argv[1])
    names = json.loads((raw / "data.json").read_text())["parts"]
    names[0] = ""
    big = lambda a: Image.fromarray(a).resize((240, 240), Image.NEAREST)
    strips = [strip(raw, names, i) for i in (0, 1)]
    for st, s in zip(strips, ("idle", "work")):
        im = Image.new("RGBA", (240 * len(st), 240))
        for j, f in enumerate(st):
            im.paste(big(f), (240 * j, 0))
        im.save(OUT / f"trap_v3_mist_compressor_{s}.png")
    big(strips[0][0]).save(OUT / "trap_v3_mist_compressor.png")
    if len(sys.argv) > 2:
        import check
        check.main(Path(sys.argv[2]))
