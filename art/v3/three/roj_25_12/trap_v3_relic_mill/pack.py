#!/usr/bin/env python3
"""Render → taśmy: python3 pack.py <katalog renderu> <katalog podglądu>. Komórka 2 px, płótno 120×120 komórek (240×240 px).

Komórka bierze część, która zajmuje w niej najwięcej miejsca, i ton z rampy materiału (tokeny + tony pomiędzy);
kontur `void-deep`, linie między bryłami, plamy i wyszczerbienia z szumu, żar szczeliny i pył domalowane na siatce.
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, zoom

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
TOK.update({"volt": "#559fe8", "volt-dark": "#275290"})        # decyzja 25.12: błękit prądu
def C(s):
    """'token' albo 'token+token' = ton w połowie drogi."""
    v = [np.array([int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)], float) for k in s.split("+")]
    return sum(v) / len(v)
N, S = 120, 6
mix = lambda **w: "+".join("+".join([k.replace("_", "-")] * n) for k, n in w.items())
ST1, ST2, ST3 = mix(ash_light=6, bone=1, flesh=1, volt_dark=1), mix(ash_light=4, bone=3, volt_dark=1), mix(ash_light=2, bone=4, volt_dark=1)
RAMP = {
    "iron": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "iron_l": "iron-shadow void void-2 wall-seam panel ash-light ash-light+flesh-dark",
    "rivet": "void void-2 panel ash-light flesh-dark",
    "chain": "iron-shadow void-2 panel ash-light ash-light+flesh-dark",
    "hopper": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "stone_d": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "stone": "void void-2 wall-seam panel ash-light ash-light+flesh-dark",
    "stone_l": "void-2 wall-seam panel ash-light ash-light ash-light+ash-light+flesh-dark ash-light+flesh-dark flesh-dark",
    "groove": "void-deep iron-shadow void void-2",
    # dawne złoto → jasna stal: chłodna szarość (popiół + kość + szczypta chłodu), na krawędzi blik
    "steel": f"void wall-seam panel ash-light {ST1} {ST1} {ST2} {ST2} {ST3} bone-shade+bone",
    "steel_d": f"void void-2 wall-seam panel panel+ash-light ash-light ash-light {ST1} {ST2}",   # obręcz manometru: ciemniejsza od tarczy
    "wood": "void-deep scab-deep scab-deep+void-2 scab-dark+panel scab-dark+ash-light",
    "cloth": "scab-deep scab-dark scab-dark scab-dark+scab scab-dark+scab scab-dark+scab+scab scab",
    "cross": "scab-dark scab+flesh-dark flesh-dark", "mark": "panel ash-light+flesh-dark flesh-dark flesh",
    "powder": "flesh-dark flesh flesh bone-shade bone-shade bone", "salt": "ash-light flesh-dark flesh flesh bone-shade bone-shade bone",
    "silver": "wall-seam panel ash-light flesh-dark flesh bone-shade", "herb": "void-2+grace-dark grace-dark grace-dark grace-dark+grace grace",
    "bone": "flesh-dark flesh bone-shade bone", "dial": "flesh-dark flesh bone-shade bone",
    "glow": "scab blood alarm", "ember": "scab blood alarm",
}
ROUGH = {"stone_l": .24, "stone": .2, "stone_d": .15, "iron": .09, "iron_l": .08, "hopper": .10, "steel": .14, "steel_d": .06, "wood": .12, "powder": .16, "salt": .2, "silver": .1, "herb": .2, "cloth": .10}
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def noise(seed, k):
    a = np.random.default_rng(seed).random((N // k + 2, N // k + 2))
    return zoom(a, k, order=1)[:N, :N] - .5


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def cells(raw, tag):
    get = lambda k: np.asarray(Image.open(raw / f"{k}_{tag}.png").convert("RGBA")).astype(float).reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)
    i, l, r = get("id"), get("lit"), get("red")
    q = get("rest") if (raw / f"rest_{tag}.png").exists() else None
    ry, rx = np.mgrid[0:N, 0:N].astype(float)
    part, z, lum, red = np.zeros((N, N), int), np.ones((N, N)), np.zeros((N, N)), np.zeros((N, N))
    for y in range(N):
        for x in range(N):
            ids = np.where(i[y, x, :, 3] > 128, i[y, x, :, 0], 0).astype(int)
            v, c = np.unique(ids, return_counts=True)
            if v[0] == 0:
                if c[0] > S * S * .5: continue
                v, c = v[1:], c[1:]
            p = v[c.argmax()]; m = ids == p
            part[y, x] = p
            z[y, x] = (i[y, x, m, 1] + i[y, x, m, 2] / 255).mean() / 255
            lum[y, x], red[y, x] = l[y, x, m, 0].mean() / 255, r[y, x, m, 0].mean() / 255
            if q is not None:                                   # komórka tej samej plamy w pozie bazowej
                rx[y, x] = q[y, x, m, 0].mean() / 255 * N - .5
                ry[y, x] = N - .5 - q[y, x, m, 1].mean() / 255 * N
    return dict(part=part, z=z, lum=lum, red=red, rx=rx, ry=ry)


def puffs(im, spots, seed):
    """Pył: (cx, cy, rx, ry, siła); trzy tony, brzeg w szachownicę; szum wędruje razem z kłębem."""
    n = gaussian_filter(np.random.default_rng(seed).normal(size=(N, N)), 2.2, mode="wrap")
    n = n / n.std() * .17
    y, x = np.mgrid[0:N, 0:N]
    d = np.full((N, N), -9.)
    for cx, cy, rx, ry, k in spots:
        if k > .05:
            d = np.maximum(d, k - .8 * np.hypot((x - cx) / rx, (y - cy) / ry) + n[(y - int(round(cy))) % N, (x - int(round(cx))) % N])
    chk = (x + y) % 2 == 0
    for lo, col, a in ((.10, "ash-light+flesh-dark", 120), (.40, "flesh-dark+flesh", 150), (.68, "flesh+bone-shade", 185)):
        m = (d > lo + .1) | ((d > lo) & chk)
        c, o = C(col), im[..., 3:] / 255.
        A = a / 255
        na = A + o * (1 - A)
        im[m] = np.concatenate([(c * A + im[..., :3] * o * (1 - A)) / np.maximum(na, 1e-6), na * 255], -1)[m]


def dot(im, x, y, col):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < N and 0 <= y < N: im[y, x] = (*C(col), 255)


HIT = 5
FLOOR = (160, 750, 400, 990)                                  # pusta posadzka na planszy
# praca: (x, y, rx, ry, siła, klatka szczytu, dryf x, dryf y na klatkę)
DUST = [(29, 72, 15, 4.5, .95, HIT, -1.6, -.9), (20, 69, 7, 5, .8, HIT + 1, -1.2, -1.5), (89, 73, 12, 4.5, .9, HIT, 1.5, -1.1), (52, 77, 17, 3.6, .75, HIT, -.6, -.5),
        (76, 77, 13, 3.4, .7, HIT, 1.2, -.6), (47, 93, 13, 4, .75, HIT + 1, -1.3, -.6), (77, 92, 15, 4.6, .8, HIT + 1, 1.2, -.9), (63, 90, 8, 3, .5, 2, .6, -.6), (60, 14, 9, 4, .6, HIT, .5, -1.)]
GROW = {-2: (.55, .3), -1: (.75, .65), 0: (1., 1.), 1: (1.15, .85), 2: (1.25, .62), 3: (1.3, .38)}


def effects(im, tape, k):
    if tape == "idle":                                         # strużka: pojedyncze ziarna i nikły obłoczek nad skrzynką
        if k: puffs(im, [(62 + k * .5, 95 - k * 1.2, 7 + k * .6, 3.6, [0, .3, .5, .55, .42, .25][k])], 21)
        return
    spots = []
    for x, y, rx, ry, s, top, dx, dy in DUST:
        a = (k - top + 2) % 8 - 2
        if a in GROW: g, q = GROW[a]; spots.append((x + dx * (a + 2), y + dy * (a + 2), rx * g, ry * g, s * q))
    puffs(im, spots, 21)
    rng = np.random.default_rng(5)
    for i in range(46):                                         # iskry: rodzą się w szczelinie, lecą w stronę obrotu
        a, born = rng.uniform(-.95, .8), (HIT + int(rng.integers(-1, 2)) if i < 22 else int(rng.integers(8))) % 8
        vx, vy, age = rng.uniform(1.5, 3.4), rng.uniform(-2.6, -.4), (k - born) % 8
        if age > 2 + (i % 3 == 0): continue
        x, y = 60 + a * 33, 67 + 5.5 * np.sqrt(1 - a * a)
        X = x + vx * age; Y = y + vy * age + .75 * age * age
        dot(im, X, Y, ["bone", "bone-shade", "alarm", "blood"][age])
        if 0 < age < 3: dot(im, X - 1, Y + (vy + 1.5 * age < 0), ["", "alarm", "blood"][age])


def layers(raw, tape, k):
    """Komórki klatki: ruchome z tej klatki, nieruchome z pozy bazowej (albo z przebiegu bare, gdy właśnie odsłonięte)."""
    info = json.loads((raw / f"info_{tape}.json").read_text())
    cur, base, bare = cells(raw, f"{tape}_{k}"), cells(raw, f"{tape}_0"), cells(raw, f"{tape}_bare")
    mov = np.isin(cur["part"], info["moving"])
    bmov = np.isin(base["part"], info["moving"])
    # komórka nieruchoma, której w pozie bazowej nie zasłania nic ruchomego, zostaje bez zmian
    keep = ~mov & ~bmov
    show = ~mov & bmov
    o = {n: np.where(keep, base[n], np.where(show, bare[n], cur[n])) for n in ("part", "z", "lum", "red")}
    y, x = np.mgrid[0:N, 0:N].astype(float)
    o["rx"], o["ry"] = np.where(mov, cur["rx"], x), np.where(mov, cur["ry"], y)
    return o, info


def pack(raw, tape, k, fx=True):
    L, info = layers(raw, tape, k)
    f = tape == "work"
    parts = {int(a): b for a, b in info["parts"].items()}
    part, z, lum, red = (L[n] for n in ("part", "z", "lum", "red"))
    on = part > 0
    im = np.zeros((N, N, 4))
    grain = noise(3, 2) * .9 + noise(8, 5) * 1.1
    if k: grain = map_coordinates(grain, [np.round(L["ry"]), np.round(L["rx"])], order=0, mode="nearest")
    by = np.tile(BAYER, (N // 2, N // 2))
    yy, xx = np.mgrid[0:N, 0:N]
    n = 6 if tape == "idle" else 8
    pulse = .2 * (1 - np.cos(2 * np.pi * k / n)) / 2 if tape == "idle" else [0, 0, .05, .12, .25, .45, .25, .1][k] + .14 * np.cos(2 * np.pi * (xx / 24 - k / 8))
    fall = min(p for p, v in parts.items() if v == "powder")   # strużka z rynny
    # linie: na dalszej z dwóch brył, tylko przy wyraźnym skoku głębokości
    is_block = np.isin(part, [q for q, v in parts.items() if v == "stone_d"])
    ln = np.zeros((N, N), bool); rim = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy, 1.)
        ln |= on & (q > 0) & (q != part) & ((z - zq > .0065) | (is_block & shift(is_block, dx, dy) & ((dx, dy) in ((1, 0), (0, 1)))))
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & ((q == 0) | ((q != part) & (zq - z > .006)))
    for p in np.unique(part[on]):
        mat = parts[p]; m = part == p
        ramp = np.array([C(s) for s in RAMP[mat].split()])
        t = np.clip(lum / .92, 0, 1) ** .8 + grain * ROUGH.get(mat, 0) + by * .05
        if mat in ("glow", "ember"):
            t = .55 + grain * .9 + (.25 if f else 0) + pulse
        elif mat not in ("powder", "groove"):
            t = t + rim * .17
        if p == fall:                                          # ziarna jadą w dół, pełna pętla na taśmę
            rows = np.where(m.any(1))[0]; h = len(rows)
            t[rows] = t[rows[(np.arange(h) - round(k * h * (1 if tape == "idle" else 3) / n)) % h]]
            if f: t = t + .22 * (((yy + xx // 2 - 3 * k) % 8) < 3) - .1
        q = np.clip((t * len(ramp)).astype(int), 0, len(ramp) - 1)
        im[m, :3] = ramp[q][m]
    if f:                                                      # smuga za korbą na kole: bez niej 14 zębów i 5 szprych co 45° „kręci się" wstecz
        big = [int(q) for q, v in info["group"].items() if v == "big"]
        lag = (np.degrees(np.arctan2(62 - yy, xx - 99)) - (90 - np.degrees(2.35) - 45 * k)) % 360
        dith = (xx + yy) % 2 == 0
        m = np.isin(part, big) & ((lag < 38) | ((lag < 68) & dith))
        im[m, :3] = im[m, :3] * .45 + C("void") * .55
    glowing = np.isin(part, [p for p, v in parts.items() if v in ("glow", "ember")])
    w = np.floor(np.clip(red * .62, 0, .62) * 6) / 6           # poświata żaru schodkami
    w = np.where(glowing, 0, w)[..., None]
    im[..., :3] = im[..., :3] * (1 - w * .75) + (C("blood") * .85 + im[..., :3] * .25) * w * .75
    im[ln & ~glowing, :3] = im[ln & ~glowing, :3] * .25 + C("void-deep") * .75
    im[on, 3] = 255
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): ring |= shift(on, dx, dy, False)
    im[ring & ~on] = (*C("void-deep"), 255)
    if fx: effects(im, tape, k)
    return Image.fromarray(np.clip(im, 0, 255).round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST), part


def strip(fr):
    o = Image.new("RGBA", (240 * len(fr), 240))
    for i, s in enumerate(fr): o.paste(s, (240 * i, 0))
    return o


def on_bg(s, bg):
    b = bg.copy(); b.alpha_composite(s); return b


def check(out):
    """(a) zero złota, (b) maska alfa jak w pierwszej wersji, (c) niebieski/zielony (tylko informacyjnie)."""
    rgb = lambda n: np.array([int(TOK[n][i:i + 2], 16) for i in (1, 3, 5)])
    for new, old in (("", "trap_relic_mill"), ("_idle", "anim_trap_relic_mill_idle"), ("_work", "anim_trap_relic_mill_work")):
        a, b = (np.asarray(Image.open(out / f"{f}.png").convert("RGBA")).astype(int) for f in ("trap_v3_relic_mill" + new, old))
        def gold(q):
            vis, R, G, B = q[..., 3] > 0, q[..., 0], q[..., 1], q[..., 2]
            exact = vis & (np.all(q[..., :3] == rgb("gold"), -1) | np.all(q[..., :3] == rgb("gold-dark"), -1))
            return int(exact.sum()), int((vis & (R - B > 25) & (G - B > 8)).sum())
        vis, R, G, B = a[..., 3] > 0, a[..., 0], a[..., 1], a[..., 2]
        print(f"trap_v3_relic_mill{new}.png {a.shape[1]}x{a.shape[0]} | gold/gold-dark, żółtawe: {gold(a)} (było {gold(b)}) | różnice alfy: {int((a[..., 3] != b[..., 3]).sum())}"
              f" | niebieskie {int((vis & (B - R > 40)).sum())}, zielone {int((vis & (G - R > 20) & (G - B > 15)).sum())}")


def preview(out, prev):
    fl = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA").crop(FLOOR)
    im = lambda n: Image.open(out / f"{n}.png").convert("RGBA")
    W = Image.new("RGBA", (1920, 1290), "#1b1a1d")
    for i, n in enumerate(("trap_relic_mill", "trap_v3_relic_mill")):
        s = im(n)
        W.paste(on_bg(s, fl), (i * 250, 0))
        W.paste(on_bg(s.resize((120, 120), 1), fl.crop((0, 0, 120, 120))), (510 + i * 130, 0))
        W.paste(on_bg(s.resize((120, 120), 0), fl.crop((0, 0, 120, 120))), (510 + i * 130, 125))
        W.paste(on_bg(s, fl).resize((480, 480), 0), (800 + i * 490, 0))
    for j, n in enumerate(("anim_trap_relic_mill_work", "trap_v3_relic_mill_work", "trap_v3_relic_mill_idle")):
        t = im(n)
        for k in range(t.width // 240): W.paste(on_bg(t.crop((240 * k, 0, 240 * k + 240, 240)), fl), (240 * k, 500 + 250 * j))
    W.save(prev / "podglad.png")


if __name__ == "__main__":
    raw, prev = Path(sys.argv[1]), Path(sys.argv[2]); out = ROOT / "assets/sprites/v3/roj"
    tapes = {}
    for tape, n in (("idle", 6), ("work", 8)):
        r = [pack(raw, tape, k) for k in range(n)]
        tapes[tape] = [a for a, _ in r]
        strip(tapes[tape]).save(out / f"trap_v3_relic_mill_{tape}.png", optimize=True)
        # test bezruchu bez pyłu i iskier: poza częściami ruchomymi, ich konturem (2 komórki), żarem i strużką nic się nie zmienia
        r = [pack(raw, tape, k, False) for k in range(n)]
        A = np.stack([np.asarray(a)[::2, ::2].astype(int) for a, _ in r])
        chg = np.any(np.abs(A - A[:1]).max(-1) > 0, 0)
        info = json.loads((raw / f"info_{tape}.json").read_text())
        near = np.any([np.isin(p, info["moving"]) for _, p in r], 0)
        for _ in range(2):
            near = np.any([near] + [shift(near, dx, dy, False) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))], 0)
        near |= np.isin(r[0][1], [int(q) for q, v in info["parts"].items() if v in ("glow", "ember", "powder")])
        print(tape, "komórki zmienne:", int(chg.sum()), "| zmiana części nieruchomych:", int((chg & ~near).sum()))
    tapes["idle"][0].save(out / "trap_v3_relic_mill.png", optimize=True)
    check(out)
    preview(out, prev)
