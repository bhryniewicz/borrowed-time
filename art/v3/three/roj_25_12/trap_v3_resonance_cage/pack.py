#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> → assets/sprites/v3/roj/trap_v3_resonance_cage_{idle,work}.png (klatka 240×240, piksel 2 px)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
RAW = Path(sys.argv[1])
N, S, PX = 120, 6, 2
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
mix = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"),
        C["ash-light"], mix("ash-light", "flesh-dark"), C["flesh-dark"]]
RAMP = {"iron": IRON, "stone": IRON,
        # dawny mosiądz = jasna stal: o ~2 stopnie jaśniejsza od żelaza korpusu, blik w stronę kości
        "brass": [C["void-deep"], C["void"], C["panel"], C["ash-light"], mix("ash-light", "bone-shade", .18), mix("ash-light", "bone-shade", .32),
                  mix("ash-light", "bone-shade", .46), mix("ash-light", "bone-shade", .6), mix("ash-light", "bone", .74), mix("ash-light", "bone", .9)],
        "cloth": [C["scab-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab"), C["scab"], C["scab"], C["scab"], mix("scab", "blood", .2), mix("scab", "flesh", .6)]}
RAMP["brass"] = [q * .45 + q.mean() * .55 + [-2, -1, 4] for q in RAMP["brass"]]   # kość jest różowa: stal ściągnięta do chłodnej szarości
RAMP["chain"] = RAMP["wire"] = IRON
MATS = [(10, "iron"), (80, "stone"), (120, "brass"), (150, "glass"), (155, "flame"), (160, "cloth"), (170, "chain"), (200, "ghost"), (205, "eye"),
        (208, "hole"), (212, "ember"), (220, "wire")]
L = np.array([-.55, .66, .51]); L /= np.linalg.norm(L)
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(n):
    im, nr, ps = (np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA")).astype(float) for k in ("id", "nrm", "pos"))
    pid, z, nn, pp = np.zeros((N, N), int), np.full((N, N), -99.), np.zeros((N, N, 3)), np.zeros((N, N, 3))
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            ids = np.where(im[s][..., 3] > 0, im[s][..., 0], 0).astype(int).ravel()
            w = np.bincount(ids)
            w[0] *= .8
            if len(w) > 170:                                # cienkie ogniwa i pręty nie mogą zniknąć
                w = w.astype(float); w[170:172] *= 1.5; w[220:] *= 1.7
            p = w.argmax()
            pid[y, x] = p
            if p:
                m = ids == p
                z[y, x] = (im[s][..., 1].ravel()[m].mean() / 255 - .5) * 160
                nn[y, x] = nr[s][..., :3].reshape(-1, 3)[m].mean(0) / 127.5 - 1
                pp[y, x] = ps[s][..., :3].reshape(-1, 3)[m].mean(0) / 255 * 160 - [80, 0, 80]
    return pid, z, nn, pp


def noise(k, seed):
    r = np.random.default_rng(seed).random((k, k))
    return np.asarray(Image.fromarray((r * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)) / 255 - .5


FR = {f["name"]: f for f in json.loads(Path(__file__).with_name("frames.json").read_text())}


def occlusion(z):
    """zagłębienia: jak dużo bliższych rzeczy jest wokół"""
    occ = np.zeros((N, N))
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            occ += np.clip((shift(z, dx, dy, -99) - z - 1.5) / 14, 0, 1) * (1.6 if dy > 0 or dx > 0 else .7) / 81
    return occ


def draw(n):
    f = FR[n]
    t, green, ghost, pulse, work = f["t"], f["green"], f["ghost"], f["pulse"], n.startswith("work")
    pid, z, nn, pos = cells(n)
    on = pid > 0
    mat = np.full((N, N), "", object)
    for b, name in MATS:
        mat[pid >= b] = name
    is_ = lambda *k: np.isin(mat.astype(str), k) & on
    X, Y, Z = pos[..., 0], pos[..., 1], pos[..., 2]
    self_lit = is_("glass", "flame", "ghost", "eye", "ember", "hole")
    lum = np.clip(nn @ L, 0, 1)
    # cień części nieruchomych zawsze z tego samego wzorca (spoczynek, potem sama bryła) – inaczej migocze
    occ = occlusion(z)
    for r in (STAT, REF):
        same = on & (pid == r[0]) & (abs(z - r[1]) < .01)
        occ = np.where(same, r[2], occ)
    v = 1.5 + 6 * lum - 7 * np.clip(occ, 0, .4)
    v += noise(30, 3) * 1.3 + noise(60, 5) * .9
    v -= np.where(is_("stone"), .5 + np.clip(14 - Y, 0, 14) * .1, 0)
    # spoiny bloków: rzędy co 7 jednostek wysokości, pionowe co 11, na przemian
    front = is_("stone") & (nn[..., 2] > .8)
    row = np.floor(Y / 6.5)
    vert = np.floor((X + row * 5.5 + 100) / 11)
    seam = front & (((vert != shift(vert, 1, 0)) | (row != shift(row, 0, 1))) & (shift(pid, 1, 0) == pid) & (shift(pid, 0, 1) == pid))
    v = np.where(seam, v - 1.8, v)
    # krawędzie: ciemna na dalszej części, jasna od strony światła na bliższej
    dark = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(pid, dx, dy), shift(z, dx, dy, -99)
        dark |= on & (q > 0) & (q != pid) & (zq - z > 1.6)
    lit = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (0, 1)):
        q, zq = shift(pid, dx, dy), shift(z, dx, dy, -99)
        lit |= on & (q != pid) & (z - zq > 1)
    v += np.where(lit & ~dark, 2 + noise(40, 9) * 2, 0)
    v = np.where(is_("chain"), np.maximum(v, 4.6), v)
    v = np.where(is_("wire"), np.clip(v, 1.5, 5), v)
    sa = np.clip(85 - Y, 0, 99) / 26
    X = np.where(is_("cloth"), X - 1.7 * sa * (np.sin(2 * np.pi * t + sa * 2.2) - np.sin(sa * 2.2)), X)
    v = np.where(is_("cloth"), 4 + 2 * np.sin(X * 1.15 + 1.2 - 2 * np.pi * t) - (82 - Y) * .08 + noise(60, 5), v)
    cross = is_("cloth") & (((abs(X - 51.4) < .9) & (abs(Y - 75) < 4)) | ((abs(X - 51.4) < 2.4) & (abs(Y - 76.4) < .8)))
    v = np.where(is_("cloth"), np.minimum(v, 8), v)
    v = np.where(cross, 9.5, v)
    v = np.where(dark, np.minimum(v - 2.6, 2.2), v)
    by = np.tile(BAYER, (N // 2, N // 2))
    idx = np.clip(np.floor(v + by * .16), 0, 9).astype(int)
    rgb = np.zeros((N, N, 3))
    for m, ramp in RAMP.items():
        rgb[is_(m)] = np.array(ramp)[idx[is_(m)]]
    # żar: światła punktowe odbite na żelazie (schodki, nie gradient)
    hot = np.zeros((N, N)); grn = np.zeros((N, N))
    nw = nn.copy()                                          # normalna kamery -> świat (pochylenie .2)
    c, s = np.cos(.2), np.sin(.2)
    nw[..., 1], nw[..., 2] = nn[..., 1] * c + nn[..., 2] * s, nn[..., 2] * c - nn[..., 1] * s
    for (px, py, pz, pw), tgt in [((0, 60, 6, 620), "c"), ((-51, 38, 11, 85), "h"), ((51, 38, 11, 85), "h"), ((24, 11, 20, 22), "h")]:
        d = np.dstack([px - X, py - Y, pz - Z]); r2 = (d ** 2).sum(-1) + 6
        e = pw * np.clip(((d / np.sqrt(r2)[..., None]) * nw).sum(-1) * .85 + .15, 0, 1) / r2
        if tgt == "c":
            grn += e * green * LIGHT * np.where(MOVE & (f["flash"] > 0), .5, 1 + .5 * f["flash"])
            hot += e * (1 - green if LIGHT else 1)
        else:
            hot += e
    metal = is_("brass", "iron", "wire", "chain")           # czerwień i zieleń nałożone na siebie dawały brąz podobny do mosiądzu
    hot, grn = np.where(metal & (grn > hot), 0, hot), np.where(metal & (hot >= grn), 0, grn)
    for e, tones in ((hot, ("scab-dark", "scab", "blood", "alarm")), (grn, ("grace-dark", "grace-dark", "grace", "grace"))):
        e = np.where(on & ~self_lit & ~is_("cloth"), e, 0) * np.where(dark, .45, 1)
        for th, tone, k in ((.22, tones[0], .34 if tones[0][0] == "g" else .6), (.55, tones[1], .5 if tones[0][0] == "g" else .55), (1.05, tones[2], .55), (2.1, tones[3], .6)):
            m = e + by * .05 > th
            kk = np.where(is_("brass"), k * .45, k * (.75 if tones[0][0] == "s" else 1))[..., None]   # stal łapie mniej odblasku, żeby została szara
            rgb[m] = (rgb * (1 - kk) + C[tone] * kk)[m]
    # rezonans: przy zamknięciu wewnętrzna krawędź obu pierścieni świeci na zielono
    if f["flash"]:
        R = np.hypot(X, Y - 62)
        ringm = MOVE & on & is_("iron", "brass")
        rgb[ringm & (R > 20) & (R < 21.6)] = C["grace"]
        rgb[ringm & (R > 25.2) & (R < 26.8)] = C["grace"]
        rgb[ringm & (abs(R - 21) < .8) & (X < -4) & (Y > 66)] = mix("grace", "bone", .5)
    # szkło: żar jaśnieje ku środkowi; zieleń wypełnia je od dołu, a uchodzi górą; ogień w kształcie rombu
    gl = is_("glass")
    n1, n2 = noise(40, 21) * 1.0 + noise(20, 22) * .8, noise(40, 31) * 1.0 + noise(20, 32) * .8
    wob = n1 * np.cos(2 * np.pi * t) + n2 * np.sin(2 * np.pi * t)
    core = 1 - np.hypot(X / 11, (Y - 58.5) / 13) + wob * .35 + pulse * .13
    gz = gl & (((Y - 49) / 23 if not f["up"] else (72 - Y) / 23) + wob * .16 < green * 1.3 - .15) if green < 1 else gl
    fsh = .16 * f["flash"]
    for th, red, gre in ((-9, C["scab-dark"], mix("void", "grace-dark", .25 + fsh)), (.02, C["scab"], mix("void", "grace-dark", .25 + fsh)),
                         (.32, mix("scab", "blood", .7), mix("void", "grace-dark", .42 + fsh)), (.62, mix("scab", "blood", .7), mix("void-2", "grace-dark", .6 + fsh))):
        rgb[gl & ~gz & (core > th)] = red
        rgb[gz & (core > th)] = gre
    fs = 1 - min(ghost / .75, 1)                            # ogień gaśnie, gdy rośnie duszek
    if fs > .05:
        # płomień-kryształ: smukły romb z odpryskami
        for scale, col, cg in ((1, C["blood"], C["grace-dark"]), (.78, C["alarm"], C["grace-dark"]), (.42, mix("alarm", "bone", .4), C["grace"]), (.2, mix("alarm", "bone", .8), mix("grace", "bone", .5))):
            hh = 1 + .12 * pulse
            w = np.interp((Y - 51) / hh / max(fs, .4) + 51, [51, 55, 60, 70], [1.5, 6, 3.6, 0]) * (1 + .1 * pulse) * max(fs, .4) + wob * 1.6
            m = gl & (abs(X - .3) < w * scale) & (Y < 51 + 20 * hh * fs * (.25 + .75 * scale)) & (Y > 51)
            rgb[m] = col
            rgb[m & gz] = cg
    for k, (x, y) in enumerate(((-6, 66), (5, 68), (6, 63), (-5, 61))):   # iskry unoszą się i wracają na dół
        y = 55 + (y - 55 + 15 * t) % 15
        m = gl & (abs(X - x) < .8) & (abs(Y - y) < .8)
        rgb[m] = C["alarm"]
        rgb[m & gz] = C["grace"]
    glint = gl & (abs(X + 8.6) < .6) & (abs(Y - 65) < 4)
    rgb[glint] = mix("alarm", "bone", .3)
    rgb[glint & gz] = mix("grace", "bone", .3)
    # duszek
    gh = is_("ghost")
    rgb[gh] = C["grace"]
    gs, gy = max(ghost, .1), 61.5 + f["gy"]
    gx, gv = X / gs, (Y - gy) / gs + 61.5
    rgb[gh & (gx + (61 - gv) * .25 > 2.6)] = C["grace-dark"]
    rgb[gh & (gx < -3) & (gv > 61)] = mix("grace", "bone", .5)
    if f["flash"]:
        rgb[gh & (gx < 1.5) & (gv > 58)] = mix("grace", "bone", .5)
    rim = gl & (shift(gh, 1, 0, False) | shift(gh, -1, 0, False) | shift(gh, 0, 1, False) | shift(gh, 0, -1, False))
    rgb[rim] = C["iron-shadow"]
    rgb[is_("eye")] = C["void-deep"]
    # płomienie zniczy i palenisko
    fl = is_("flame")
    fx = np.abs(np.abs(X) - 51); fy = Y - 32
    rgb[fl] = C["blood"]
    rgb[fl & (fx * 1.5 + fy * .62 < 6.6)] = C["alarm"]
    rgb[fl & (fx * 1.7 + fy * .8 < 4.2)] = mix("alarm", "bone", .4)
    em = is_("ember")
    rgb[em] = C["blood"]; rgb[em & (abs(X - 24) < 1.3 + .7 * (pulse > .6)) & (Y < 12 + 1.2 * max(pulse, 0))] = C["alarm"]
    out = np.zeros((N, N, 4), np.uint8)
    out[on] = np.dstack([np.clip(rgb, 0, 255), np.full((N, N), 255)])[on].astype(np.uint8)
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"].astype(int), 255)
    return Image.fromarray(out).resize((N * PX, N * PX), Image.NEAREST)


def reference(n):
    c = cells(n)
    return c[0], c[1], occlusion(c[1])


if __name__ == "__main__":
    STAT, REF = reference("stat"), reference("idle0")
    d = Path(sys.argv[2])
    strips, moving = {}, {}
    LIGHT = 0                                               # próba: bez zmiany światła bryły nieruchome mają być identyczne
    dry = {}
    for a, cnt in (("idle", 6), ("work", 8)):
        for k in range(cnt):
            p, zz, *_ = cells(f"{a}{k}")
            MOVE = (p != STAT[0]) | (abs(zz - STAT[1]) > .01)
            dry[a, k] = (np.asarray(draw(f"{a}{k}"))[::PX, ::PX].astype(int), MOVE)
    still = (STAT[0] > 0) & (STAT[0] // 5 != 30) & (STAT[0] != 212)
    for q, m in dry.values():                               # komórka obok ruchomej części może zmienić obrys
        for g in (m, shift(m, 1, 0), shift(m, -1, 0), shift(m, 0, 1), shift(m, 0, -1)):
            still &= ~g
    ref = dry["idle", 0][0]
    print("komórki stale nieruchome:", int(still.sum()), "| różne przy stałym świetle:", sum(int(((q != ref).any(-1) & still).sum()) for q, _ in dry.values()))
    LIGHT = 1
    for a, cnt in (("idle", 6), ("work", 8)):
        fr, mv = [], np.zeros((N, N), bool)
        for k in range(cnt):
            p, zz, *_ = cells(f"{a}{k}")
            MOVE = (p != STAT[0]) | (abs(zz - STAT[1]) > .01)
            mv |= MOVE
            fr.append(draw(f"{a}{k}"))
        strips[a], moving[a] = fr, mv
        o = Image.new("RGBA", (240 * cnt, 240))
        for k, im in enumerate(fr):
            o.paste(im, (240 * k, 0))
        o.save(OUT / f"trap_v3_resonance_cage_{a}.png", optimize=True)
    strips["idle"][0].save(OUT / "trap_v3_resonance_cage.png", optimize=True)
    # kontrola: brak złota, sylwetka i komórki jak w pierwszej wersji
    gold = [tuple(C[k].astype(int)) for k in ("gold", "gold-dark")]
    for new, old in (("", "trap_resonance_cage"), ("_idle", "anim_trap_resonance_cage_idle"), ("_work", "anim_trap_resonance_cage_work")):
        A, B = (np.asarray(Image.open(OUT / f"{q}.png").convert("RGBA")).astype(int) for q in ("trap_v3_resonance_cage" + new, old))
        c, op = A[..., :3], A[..., 3] > 0
        hue = op & (c[..., 0] > c[..., 2] + 30) & (c[..., 1] > c[..., 2] + 15)
        print(new or "spoczynek", A.shape, "złoto:", sum(int(((c == g).all(-1) & op).sum()) for g in gold), "złotawe:", int(hue.sum()), "| alfa różna:",
              [int((A[:, k:k + 240, 3] != B[:, k:k + 240, 3]).sum()) for k in range(0, A.shape[1], 240)],
              "| nieb.:", int((op & (c[..., 2] > c[..., 0] + 40) & (c[..., 2] > c[..., 1] + 20)).sum()), "ziel.:", int((op & (c[..., 1] > c[..., 0] + 20) & (c[..., 1] > c[..., 2] + 10)).sum()))
    # podgląd: stara | nowa (spoczynek, zamknięcie) w 240 i 120 px na posadzce, niżej stare i nowe klatki pracy
    fl = Image.open(d.parents[1] / "poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA").crop((560, 915, 1390, 1075))
    p = Image.new("RGBA", (1920, 990), "#1b1a1d")
    for y in range(0, 480, 160):
        for x in range(0, 1920, 830):
            p.paste(fl, (x, y))
    p.paste("#1b1a1d", (0, 480, 1920, 990))
    ow = Image.open(OUT / "anim_trap_resonance_cage_work.png").convert("RGBA")
    pairs = [Image.open(OUT / "trap_resonance_cage.png").convert("RGBA"), strips["idle"][0], ow.crop((960, 0, 1200, 240)), strips["work"][4]]
    for k, im in enumerate(pairs):
        p.alpha_composite(im, (20 + 260 * k, 10)); p.alpha_composite(im.resize((120, 120), Image.LANCZOS), (80 + 260 * k, 300))
        p.alpha_composite(im.resize((120, 120), 0), (1200 + 150 * k, 300))
    for k, im in enumerate(strips["work"]):
        p.alpha_composite(im, (240 * k, 740))
    p.alpha_composite(ow, (0, 490))
    p.save(d / "podglad.png")
    pairs[1].resize((720, 720), 0).save(d / "x3.png")
