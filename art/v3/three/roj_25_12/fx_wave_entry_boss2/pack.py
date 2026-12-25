#!/usr/bin/env python3
"""python3 pack.py <surowe> [katalog podglądu] → assets/sprites/v3/roj/fx_wave_entry_boss2_{loop,close}.png (komórka 2 px, tony z tokenów)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
RAW = Path(sys.argv[1])
S, PX, TAU = 4, 2, 2 * np.pi
STRIPS = {"boss": (8, 160, 180, 80, 148), "boss_loop": (6, 160, 180, 80, 148), "boss_close": (8, 160, 180, 80, 148)}
FPS = {"boss": 10, "boss_loop": 8, "boss_close": 12}
HF = 4  # hit_frame zamknięcia
NAME = {"boss_loop": "loop", "boss_close": "close"}
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
mix = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = np.array([C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark"), C["flesh-dark"]])
BRASS = np.array([C["void-deep"], C["iron-shadow"], mix("void", "gold-dark", .25), mix("void", "gold-dark", .5), mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .3), mix("gold-dark", "gold", .6), C["gold"], C["gold"]])
HORN = np.array([C["void-deep"], C["iron-shadow"], C["scab-deep"], mix("scab-deep", "scab-dark"), C["scab-dark"], mix("scab-dark", "panel"), mix("panel", "flesh-dark", .4), mix("panel", "flesh-dark", .75), C["flesh-dark"], C["flesh"]])
ECTO = np.array([mix("void", "grace-dark", .45), mix("void", "grace-dark", .75), C["grace-dark"], mix("grace-dark", "grace"), C["grace"], mix("grace", "bone", .4)])
FIRE = np.array([C["void-deep"], C["scab-deep"], C["scab-dark"], C["scab"], C["blood"], C["alarm"], mix("alarm", "gold", .6), mix("gold", "bone", .6)])
L = np.array([-.55, .66, .51]); L /= np.linalg.norm(L)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
HIT = {("boss", 4): .4, ("boss_close", HF): .3}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill); h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def tile(k, seed):  # gładki, kafelkowy szum 64×64, k węzłów na bok
    r = np.random.default_rng(seed).random((k, k)); g = np.arange(64) / 64 * k; i = g.astype(int); f = g - i; f = f * f * (3 - 2 * f)
    j = (i + 1) % k
    a = r[i][:, i] * (1 - f) + r[i][:, j] * f; b = r[j][:, i] * (1 - f) + r[j][:, j] * f
    return a * (1 - f[:, None]) + b * f[:, None] - .5


N1, N2, N3 = tile(8, 1), tile(16, 2), tile(32, 3)
smp = lambda n, x, y: n[np.floor(y).astype(int) % 64, np.floor(x).astype(int) % 64]


def cells(kind, f, w, h):
    im, nr, ps = (np.asarray(Image.open(RAW / f"{kind}_{f}_{k}.png").convert("RGBA")).astype(float).reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4) for k in ("id", "nrm", "pos"))
    ids = np.where(im[..., 3] > 0, im[..., 0], 0).astype(int)
    pid = np.zeros((h, w), int)
    wt = np.ones(256); wt[0] = .8; wt[140] = 1.5; wt[152] = 1.6; wt[190:200] = 2.4; wt[40:60] = 1.7
    for y, x in zip(*np.nonzero(ids.any(-1))):
        pid[y, x] = (np.bincount(ids[y, x], minlength=256) * wt).argmax()
    m = (ids == pid[..., None]) & (pid[..., None] > 0); c = np.maximum(m.sum(-1), 1)
    avg = lambda a: (a * m).sum(-1) / c
    z = np.where(pid > 0, (avg(im[..., 1]) / 255 - .5) * 256, -199.)
    return pid, z, np.dstack([avg(nr[..., i]) / 127.5 - 1 for i in range(3)]), np.dstack([avg(ps[..., i]) / 255 for i in range(3)])


def blur(m, r):
    a = m.astype(float)
    for _ in range(2):
        for ax in (0, 1):
            k = np.ones(2 * r + 1) / (2 * r + 1); a = np.apply_along_axis(lambda v: np.convolve(v, k, "same"), ax, a)
    return a


def draw(kind, f):
    n, w, h, ax, ay = STRIPS[kind]
    boss, k, close = True, 1.4, kind == "boss_close"
    pid, z, nn, pos = cells(kind, f, w, h)
    ph = (f - 8) % 6 / 6 if kind == "boss" else (5 + f) % 6 / 6  # klatka 0 = faza ostatniej klatki otwarcia
    flash = HIT.get((kind, f), 0)
    on = pid > 0
    yy, xx = np.mgrid[:h, :w]; dx, dy = xx + .5 - ax, yy + .5 - ay
    by = BAYER[yy % 4, xx % 4]
    r_ = lambda a, b: (pid >= a) & (pid < b)
    iron, stone, brass, glyph, rift, hole, crack, ecto, rune, horn = r_(10, 60), r_(60, 130), r_(130, 140), pid == 140, pid == 150, pid == 151, pid == 152, r_(160, 190), r_(190, 200), r_(200, 220)
    rgb = np.zeros((h, w, 3)); al = np.zeros((h, w)); al[on] = 1
    # bryły: światło z lewej-góry, krawędzie, żar od środka
    solid = iron | stone | brass | horn
    lum = np.clip(nn @ L, 0, 1)
    nz = smp(N2, xx, yy) * 1.4 + smp(N3, xx, yy) * 1.2
    v = 1.1 + 5.6 * lum + nz
    dark = np.zeros_like(on); lit = np.zeros_like(on)
    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(pid, a, b), shift(z, a, b, -199.); dark |= solid & (q != pid) & (q > 0) & (zq - z > 1.2)
    for a, b in ((1, 0), (0, 1)):
        q, zq = shift(pid, a, b), shift(z, a, b, -199.); lit |= solid & (q != pid) & (z - zq > .8)
    v += np.where(r_(40, 60), 2.2, 0)  # łańcuchy jaśniejsze od pokrywy
    v += np.where(lit & ~dark, 1.7, 0); v = np.where(dark, np.minimum(v - 2.4, 2), v)
    idx = np.clip(np.floor(v + by * .5), 0, 9).astype(int)
    for m, R in ((iron | stone, IRON), (brass, BRASS), (horn, HORN)):
        rgb[m] = R[idx[m]]
    glow = rift | hole | crack
    near = blur(glow, 4) * 2.1 + blur(glow, 9) * 1.5 + flash * .8
    if close and f >= HF:
        near = near * [.8, .55, .35, .2][f - HF] + ([.5, .15, 0, 0][f - HF]) * np.clip((np.hypot(dx, dy / .41) - 40) / 22, 0, 1)  # żar tylko po obrzeżu
    fac = np.clip(.45 - .75 * nn[..., 1] * (dy < 0) + .4 * (nn @ np.array([0, .2, .9])), .15, 1)  # spód i strona szczeliny
    e = near * fac + by * .12
    for th, t, q in ((.22, "scab-dark", .55), (.42, "scab", .55), (.72, "blood", .5), (1.15, "alarm", .5)):
        m = solid & (e > th); rgb[m] = rgb[m] * (1 - q) + C[t] * q
    # wnętrze szczeliny
    if rift.any():
        u, t, hw = pos[..., 0] * 2 - 1, pos[..., 1], pos[..., 2] * 64
        d = (1 - np.abs(u)) * hw
        flow = smp(N1, xx * 1.6 + 7, yy + ph * 64) * 7 + smp(N2, xx * 2, yy + ph * 64) * 5
        d2 = np.maximum(0, d + flow * np.clip(d / 4, 0, 1)) / k
        lv = np.select([d2 < 1.0, d2 < 2.4, d2 < 4.6, d2 < 7.6, d2 < 10.4, d2 < 13], [6, 5, 4, 3, 2, 1], 0)
        lv = np.where(d < .9, 7, lv)
        lv = np.maximum(lv, np.where(d2 > 2.4, np.clip(np.floor(4.8 - t * 17 + flow * .35 + by * .6), 0, 5), 0)).astype(int)
        lv = np.clip(lv + round(flash * 3), 0, 7)
        rgb[rift] = FIRE[lv[rift]]
        # ślepia hordy w ciemnym środku
        full = kind == "boss_loop" or (kind == "boss" and f >= 5) or (close and f < 2)
        eyes = [(-2, 32, 2), (4, 47, 1), (4, 21, 4)] if not boss else [(5, 62, 3)]
        for i, (ex, ey, bl) in enumerate(eyes):
            if not full or (kind == "boss_loop" and f == bl):
                continue
            gap = 2 if not boss else 6
            for s in (-1, 1):
                for a in range(3 if not boss else 6):
                    for b in range(1 if not boss else 3):
                        X, Y = ax + ex + s * (gap + a), ay - ey - (a // 2 if boss else a) - b
                        if rift[Y, X]:
                            rgb[Y, X] = FIRE[6 if b == 0 and a < (2 if not boss else 4) else 5]
    if hole.any():
        r = pos[..., 0]; fl = smp(N2, xx + 9, yy * 2 + ph * 64) * .45 + smp(N1, xx, yy * 2 - ph * 64) * .4
        lv = np.clip(np.floor(5.9 - 4.2 * r + fl * 4 + flash * 2 + (dy < -2) * .6), 1, 6).astype(int)
        rgb[hole] = FIRE[lv[hole]]
    # pęknięcia posadzki
    pul = .5 + .5 * np.cos(TAU * ph)
    rr = np.hypot(dx, dy / .41)
    if close and f >= HF:
        hot = [6, 4.6, 3.4, 2.4][f - HF] + 0 * rr
    else:
        hot = ([5.3, 5.3, 5.2, 5, 5, 5, 5, 5][f] if kind == "boss" else 5) - np.clip(rr / k - 32, 0, 30) * .13 + pul * .5
    lv = np.clip(np.floor(hot + by * .9), 1, 6).astype(int)
    rgb[crack] = FIRE[lv[crack]]
    # runy: każda ma własną fazę, u szczytu zielenieje brzeg
    for i in range(6):
        m = pid == 190 + i
        if m.any():
            o = np.sin(TAU * (f / 6 + i * 5 / 12))
            rgb[m] = FIRE[5 if o > .5 else 4 if o > -.5 else 3]
            top = m & ~shift(m, 0, 1, False)
            rgb[top] = FIRE[7 if o > .8 else 6 if o > .5 else 5 if o > -.5 else 4]
    # znak pokrywy: żar → zieleń zamknięcia
    if glyph.any():
        ty = glyph & (nn[..., 1] > .2); base = [("scab", "scab-dark"), ("blood", "scab"), ("alarm", "scab"), ("alarm", "blood"), ("bone", "gold"), ("grace", "grace-dark"), ("grace", "grace-dark"), ("grace", "grace-dark")][f]
        rgb[glyph] = C[base[1]]; rgb[ty] = C[base[0]]
    # ektoplazma: kule zlane w języki, próg światła
    if ecto.any():
        st = pos[..., 1] * (not close or f < HF)                # postrzępienie ku końcom języków
        tear = ecto & (smp(N2, xx * 2, yy * 1.5 + ph * 64) + smp(N3, xx * 2, yy + ph * 64) * .6 > .62 - st * .62) & (st > .3)
        ecto &= ~tear; on &= ~tear; al[tear] = 0; pid[tear] = 0
        le = .6 + 3.3 * lum + smp(N2, xx * 1.5, yy + ph * 64) * 3 - st * .8
        same = np.zeros_like(on)
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            same |= ecto & ~shift(ecto, a, b, False)
        ii = np.clip(np.floor(le + by * .5), 0, 5).astype(int); ii = np.where(same, np.maximum(ii - 2, 0), ii)
        rgb[ecto] = ECTO[ii[ecto]]; al[ecto] = np.where(same, .62, .88)[ecto]
    # kontur void brył
    o = np.zeros_like(on)
    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        o |= shift(solid | glyph | rune, a, b, False)
    o &= ~on; rgb[o] = C["void-deep"]; al[o] = 1
    # poświata: schodki z ditherem, czerwona od żaru, zielona od ektoplazmy; plama światła na posadzce
    free = ~on & ~o
    str_ = {"boss": [.6, .9, 1, 1.1, 1.35, 1.2, 1.1, 1.1], "boss_loop": [1.1 + .12 * np.sin(TAU * i / 6) for i in range(6)],
            "boss_close": [1.1, 1.05, 1.1, 1.2, 1.6, .9, .5, .3]}[kind][f]
    gr = blur(glow, 5) * 1.0 + blur(glow, 10) * .8
    ge = blur(ecto, 4) * 1.1
    pool = np.clip(1.05 - rr / 70, 0, 1) * .75
    fade = np.clip(np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]) / 7, 0, 1)
    a = np.maximum(gr, pool) * str_ * .62 * fade; a = np.floor(np.clip(a, 0, .6) * 10 + by * .9 + .5) / 10
    m = free & (a > .05); rgb[m] = np.where((a > .32)[..., None], C["blood"], C["scab"])[m]; al[m] = np.clip(a, 0, .5)[m]
    b = np.floor(np.clip(ge * fade, 0, .5) * 8 + by * .9) / 8
    m = free & (b > .05) & (b > a * .8); rgb[m] = C["grace-dark"]; al[m] = np.clip(b, 0, .45)[m]
    # iskry
    if not (close and f == 7):
        rng = np.random.default_rng(12)
        cnt = 26 if not boss else 46
        for i in range(cnt):
            x0, y0, sp, p0, wob = rng.uniform(-30, 34) * k, rng.uniform(-6, 40), rng.uniform(34, 62) * k, rng.random(), rng.random()
            green = i % 4 == 0
            if kind == "boss" and f < 1:
                continue
            p = (p0 + ph) % 1; X = int(ax + x0 * (1 + .25 * p) + 2.5 * np.sin(TAU * (p + wob))); Y = int(ay - y0 - p * sp)
            if close and Y < ay - [104, 84, 52, 24, 44, 30, 18][f]:
                continue
            for q in range(2 if p < .5 else 1):
                if 1 <= X < w - 1 and 1 <= Y + q < h - 1 and not on[Y + q, X]:
                    rgb[Y + q, X] = (C["grace"] if p < .6 else C["grace-dark"]) if green else FIRE[6 if p < .25 else 5 if p < .6 else 4]; al[Y + q, X] = 1
    # uderzenie pokrywy: pierścień pyłu i błysk po posadzce
    if close and f in (HF, HF + 1):
        r0 = [66, 73][f - HF]; m = (abs(rr - r0) < [2.6, 1.2][f - HF]) & ~solid & (smp(N2, xx * 2, yy * 3) > [-.3, -.05][f - HF]) & (abs(dx) < 78)
        rgb[m] = FIRE[[7, 4][f - HF]]; al[m] = [1, .7][f - HF]
    out = np.dstack([np.clip(rgb, 0, 255), np.clip(al, 0, 1) * 255]).round().astype(np.uint8); out[out[..., 3] == 0] = 0
    return Image.fromarray(out).resize((w * PX, h * PX), Image.NEAREST)


def preview(d, fr):
    src = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    fl = src.crop((420, 590, 1380, 950)); W = 4 * 328; rows = [("boss", [6, 7]), ("boss_loop", [0, 1, 2, 3]), ("boss_loop", [4, 5]), ("boss_close", [0, 1, 2, 3]), ("boss_close", [4, 5, 6, 7])]
    p = Image.new("RGBA", (W, len(rows) * 368 + 1080), "#1b1a1d")
    for r, (kd, ii) in enumerate(rows):
        if r in (1, 3, 4): p.paste(fl.resize((W, 368)), (0, r * 368))
        for i, f in enumerate(ii): p.alpha_composite(fr[kd][f], (i * 328 + 4, r * 368 + 4))
    big = Image.new("RGBA", (438, 360), "#1b1a1d"); big.paste(fl.crop((0, 0, 438, 360))); big.alpha_composite(fr["boss_close"][7], (59, 0)); p.paste(big.resize((1314, 1080), Image.NEAREST), (0, len(rows) * 368))
    p.save(d / "podglad.png")
    seq = [("boss", i) for i in range(8)] + [("boss_loop", i % 6) for i in range(1, 19)] + [("boss_close", i) for i in range(8)] + [("boss_close", 7)] * 8
    bg = src.crop((380, 590, 840, 960)); gif = []
    for kd, i in seq:
        c = bg.copy(); c.alpha_composite(fr[kd][i], (70, 5)); gif.append(c.convert("RGB").quantize(128, dither=0))
    gif[0].save(d / "podglad.gif", save_all=True, append_images=gif[1:], duration=[int(1000 / FPS[a[0]]) for a in seq], loop=0)


if __name__ == "__main__":
    fr = {kd: [draw(kd, i) for i in range(s[0])] for kd, s in STRIPS.items()}
    arr = lambda im: np.asarray(im).astype(int)
    dif = lambda a, b: int((abs(arr(a) - arr(b)).max(-1) > 0).sum()) // PX ** 2
    old = Image.open(OUT / "fx_wave_entry_boss.png").convert("RGBA").crop((7 * 320, 0, 8 * 320, 360))  # tylko odczyt
    print("pętla 0 vs gotowa boss[7], różnych komórek:", dif(fr["boss_loop"][0], old))
    print("pętla, kolejne klatki:", [dif(fr["boss_loop"][i], fr["boss_loop"][(i + 1) % 6]) for i in range(6)], "| pętla 5 → zamknięcie 0:", dif(fr["boss_loop"][5], fr["boss_close"][0]))
    for kd, nm in NAME.items():
        n, w, h, *_ = STRIPS[kd]; s = Image.new("RGBA", (n * w * PX, h * PX))
        for i, im in enumerate(fr[kd]):
            s.paste(im, (i * w * PX, 0)); a = arr(im)[..., 3]; e = max(a[0].max(), a[-1].max(), a[:, 0].max(), a[:, -1].max())
            if e: print("UWAGA styk z krawędzią", nm, i, e)
        s.save(OUT / f"fx_wave_entry_boss2_{nm}.png", optimize=True); print(nm, s.size)
    if len(sys.argv) > 2:
        preview(Path(sys.argv[2]), fr)
