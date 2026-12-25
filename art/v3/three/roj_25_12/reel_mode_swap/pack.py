#!/usr/bin/env python3
"""python3 pack.py <katalog rendera> [podglad.png zrzut_gry.png] -> assets/sprites/v3/roj/reel_mode_swap_*.png

Render ×8 schodzi do kratki, tony to rampy z tokenów, kontur `void-deep`, wynik ×2. Rolety to dwa gotowe obrazy
przesuwane o całe piksele kratki, więc powierzchnia nie migocze. Iskry i para malowane tutaj (bez three.js).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
S, SEAM = 8, 88
SLIDE = [22, 58, 88, 88, 88, 74, 40, 10]                    # wysunięcie rolety w kratkach (88 = zamknięta)
WHEEL = [0, 0, 0, 45, 90, 90, 90, 90]
SWAP = 4                                                   # na tej klatce gra podmienia bębny
SHUT_AT, STEAM_AT, BADGE_AT = (107, 226), (39, 292), (175, 180)   # lewy górny róg klatki w panelu 519×1080


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"], mix("ash-light", "flesh-dark", .5)]
BRASS = [C["iron-shadow"], mix("void", "gold-dark", .3), mix("void", "gold-dark", .55), mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .4), mix("gold-dark", "gold", .8), mix("gold", "bone", .25)]
RED = [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .6), C["scab"], mix("scab", "blood", .5), C["blood"]]
HORN = [C["void-deep"], C["scab-deep"], C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]
RAMP = {"slat": IRON[:7], "strap": IRON[1:], "beam": IRON[1:], "fang": IRON[1:] + [C["flesh-dark"]], "plate": IRON[:8], "rivet": IRON[3:], "steel": IRON[2:] + [C["flesh-dark"]],
        "frame": IRON[1:], "stud": BRASS, "brass": BRASS, "knob": BRASS, "grip": RED, "horn": HORN, "field": IRON}


def noise(shape, seed, *sig):
    r = np.random.default_rng(seed)
    a = sum(nd.gaussian_filter(r.standard_normal(shape), s) * np.max(np.atleast_1d(s)) * w for s, w in sig)
    return a / a.std()


def shift(a, dx, dy, fill=0):
    return nd.shift(a, (dy, dx), order=0, cval=fill)


def over(rgb, m, col, k):
    k = np.broadcast_to(np.clip(k, 0, 1), m.shape)
    return np.where(m[..., None], rgb + (np.asarray(col) - rgb) * k[..., None], rgb)


def draw(raw, shot, names):
    im = np.asarray(Image.open(raw / f"{shot}_id.png").convert("RGBA")).astype(int)
    lt = np.asarray(Image.open(raw / f"{shot}_lit.png").convert("RGBA")).astype(float)
    H, W = im.shape[0] // S, im.shape[1] // S
    cell = lambda a: a.reshape(H, S, W, S, -1).swapaxes(1, 2).reshape(H, W, S * S, -1)
    im, lt = cell(im), cell(lt)
    ids = np.where(im[..., 3] > 200, im[..., 0], 0)
    part, z, lit = np.zeros((H, W), int), np.full((H, W), 200.), np.zeros((H, W))
    for y in range(H):
        for x in range(W):
            v, c = np.unique(ids[y, x], return_counts=True)
            p = v[c.argmax()]
            if p:
                m = ids[y, x] == p
                part[y, x], z[y, x] = p, ((im[y, x, m, 1] + im[y, x, m, 2] / 255) * 60 / 255).mean()
                lit[y, x] = lt[y, x, m, 0].mean() / 255
    mat, on = np.array([""] + names[1:], dtype=object)[part], part > 0
    big, fine = noise((H, W), 3, (2.6, 1), (6, 1)), noise((H, W), 8, (.8, 1))
    ao = np.clip((z - nd.minimum_filter(nd.gaussian_filter(z, .8), 5) - 1.5) / 10, 0, 1) * on
    lum = lit * (1 - .5 * ao) + big * .035 + fine * .02
    rgb = np.zeros((H, W, 3))
    for k, r in RAMP.items():
        m = mat == k
        rgb[m] = np.array(r)[np.clip(lum * len(r) * .95, 0, len(r) - 1).astype(int)][m]
    iron = np.isin(mat, ["slat", "strap", "beam", "frame", "plate"])
    streak = nd.gaussian_filter1d(np.random.default_rng(4).standard_normal((H, W)), 5, axis=0) * 3 + big * .6
    rgb = over(rgb, iron & (streak > 1.7), C["scab"], .20)
    rgb = over(rgb, iron & (streak < -1.7), C["void-deep"], .4)
    rgb = over(rgb, (mat == "brass") & (big > 1.3), mix("void", "grace-dark", .5), .25)
    far = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        far |= (shift(z, dx, dy, 200) - z > 1) & (shift(part, dx, dy) != part)
    warm = np.isin(mat, ["brass", "knob", "stud"])
    rgb = over(rgb, far & on & iron & (lum > .25), C["flesh-dark"], .35)
    rgb = over(rgb, far & warm & (lum > .3), mix("gold", "bone", .3), .5)

    f = mat == "field"
    if f.any():                                             # emalia: gładka na napis, przetarta przy krawędzi
        ys, xs = np.nonzero(f)
        yy, xx = np.mgrid[0:H, 0:W]
        t, edge = (yy - ys.min()) / np.ptp(ys), np.minimum(np.minimum(xx - xs.min(), xs.max() - xx), np.minimum(yy - ys.min(), ys.max() - yy))
        lo, hi, dk = (C["scab-dark"], mix("scab-dark", "scab", .55), C["scab-deep"]) if shot == "battle" else (mix("void", "gold-dark", .13), mix("void", "gold-dark", .26), C["void-deep"])
        base = np.where((t < .5)[..., None], hi, lo)
        base = np.where((yy == ys.min() + 1)[..., None], dk, base)
        base = np.where(((edge < 4) & (big + fine * .6 - edge * .3 > .8))[..., None], dk, base)
        rgb = np.where(f[..., None], np.where((edge < 1)[..., None], C["void-deep"], base), rgb)
    ln = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ln |= on & (shift(part, dx, dy) > 0) & (shift(part, dx, dy) != part) & (z - shift(z, dx, dy, 200) > 1.2)
    ln &= ~np.isin(mat, ["field", "rivet", "stud"])
    rgb = np.where(ln[..., None], C["void-deep"], rgb)
    al = on.astype(float)
    ol = nd.binary_dilation(on) & ~on
    rgb[ol], al[ol] = C["void-deep"], 1
    return rgb, al


def blend(dst, rgb, al):
    a = al[..., None]
    t = a + dst[..., 3:] * (1 - a)
    dst[..., :3] = np.where(t > 0, (rgb * a + dst[..., :3] * dst[..., 3:] * (1 - a)) / np.maximum(t, 1e-6), 0)
    dst[..., 3:] = t


def moved(rgb, al, dy):
    o, a = np.zeros_like(rgb), np.zeros_like(al)
    h = al.shape[0]
    if dy <= 0:
        o[:h + dy], a[:h + dy] = rgb[-dy or 0:], al[-dy or 0:]
    else:
        o[dy:], a[dy:] = rgb[:-dy], al[:-dy]
    return o, a


def image(f, k=2):
    out = np.dstack([np.clip(f[..., :3], 0, 255), np.clip(f[..., 3], 0, 1) * 255]).round().astype(np.uint8)
    out[out[..., 3] == 0] = 0
    im = Image.fromarray(out)
    return im.resize((im.width * k, im.height * k), Image.NEAREST)


def shutter(raw, names):
    tops = {a: draw(raw, f"top_{a}", names[f"top_{a}"]) for a in (0, 45, 90)}
    bot, frames = draw(raw, "bottom", names["bottom"]), []
    H, W = bot[1].shape
    for i, d in enumerate(SLIDE):
        f = np.zeros((H, W, 4))
        t, b = moved(*tops[WHEEL[i]], d - SEAM), moved(*bot, SEAM - d)
        blend(f, *b)
        # cień: rolet na bębnach i górnej rolety na dolnej
        sh = nd.shift(nd.gaussian_filter(t[1], 1.6), (5, 2), order=1, cval=0) * .7
        sh = np.maximum(sh, nd.shift(nd.gaussian_filter(b[1], 1.6), (-2, 1), order=1, cval=0) * .5 * (b[1] == 0))
        if i in (2, 3, 4):
            sh *= b[1] > 0
        blend(f, np.broadcast_to(C["void-deep"], f[..., :3].shape), np.floor(sh * 6) / 6)
        blend(f, *t)
        if i in (2, 3):                                     # iskry z uderzenia o szew
            r = np.random.default_rng(5)
            for _ in range(38):
                x0, vx, vy = r.uniform(4, W - 4), r.normal(0, 7), r.uniform(-9, -1)
                q = 1 if i == 2 else 2.1
                if i == 3 and r.random() < .45:
                    continue
                for s in range(3 if i == 2 else 2):
                    u = q - s * .13
                    x, y = int(x0 + vx * u), int(SEAM + 1 + vy * u + 3.4 * u * u)
                    if 0 <= x < W and 0 <= y < H:
                        f[y, x, :3] = [C["bone"], C["gold"], C["alarm"]][min(2, s + (i == 3))]
                        f[y, x, 3] = 1
        frames.append(image(f))
    return frames


def steam():
    """Dwa dysze przy końcach szwu; kłąb rośnie na zewnątrz i w górę, stygnie i rzednie. Alfa ciągła."""
    W, H, frames, r = 220, 110, [], np.random.default_rng(21)
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    # kłąb: chwila narodzin, zasięg, unoszenie, wielkość, strona, faza skrętu
    seeds = [(r.uniform(0, 2), r.uniform(-.25, 1), r.uniform(0, 1), r.uniform(.45, 1.3), k % 2 * 2 - 1, r.uniform(0, 6.3)) for k in range(150)]
    for i in range(6):
        h, dens = np.zeros((H, W)), np.zeros((H, W))
        for born, far, up, big, side, ph in seeds:
            t = i + .9 - born
            if t <= 0:
                continue
            e = 1 - np.exp(-t * .75)
            x = W / 2 + side * (76 + far * 32 * e) + np.sin(ph + t * .7) * 2.5 * e
            y = 56 - up * 30 * e * (.35 + .65 * abs(far)) - t * 2.6 * up + (1 - up) * np.cos(ph) * 7 * e
            rad = (2.2 + 6.8 * e) * big
            a = np.clip(1.2 - .21 * t - .25 * max(0, t - 3) * (big < .9), 0, 1)
            d = np.hypot(xx - x, yy - y) / rad
            h = np.maximum(h, np.sqrt(np.clip(1 - d * d, 0, 1)) * rad)
            dens = 1 - (1 - dens) * (1 - np.clip(1 - d, 0, 1) ** .7 * .6 * a)
        n = noise((H, W), 60 + i, (1.2, .7), (3.2, 1))
        dens = np.clip(dens + n * (.05 + .02 * i) * (dens > .02) - .05, 0, 1)
        dens *= np.clip(np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) / 7, 0, 1)
        gy, gx = np.gradient(nd.gaussian_filter(h, 1.1))
        lum = np.clip(.52 + (gx + gy) * .24 + n * .05 + dens * .22 - i * .045, 0, 1)
        cols = np.array([mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4), mix("ash-light", "flesh", .5), mix("ash-light", "bone-shade", .65), mix("ash-light", "bone", .8), C["bone"]])
        frames.append(image(np.dstack([cols[np.clip(lum * 7, 0, 6).astype(int)], dens * .94])))
    return frames


def strip(frames):
    t = Image.new("RGBA", (sum(f.width for f in frames), frames[0].height))
    for k, f in enumerate(frames):
        t.paste(f, (k * f.width, 0))
    return t


def font(px):
    return ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), px)


def text(im, xy, s, col="#b18b8b", px=16):
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    d.text((xy[0] + 2, xy[1] + 2), s, font=font(px), fill="#0d0c0f", anchor="mm")
    d.text(xy, s, font=font(px), fill=col, anchor="mm")


def preview(shut, st, badge, path, shot):
    """Panel z prawdziwego zrzutu gry (przerwa); tryb bitewny = ta sama rama z symbolami zaklęć z gry (makieta)."""
    calm = Image.open(shot).convert("RGBA").crop((1401, 0, 1920, 1080))
    war = calm.copy()
    slots = json.loads((ROOT / "assets/ui/side_panel/v6/side-panel-slots.json").read_text())
    clean = Image.open(ROOT / "assets/ui/side_panel/v6/side-panel-top-wall.png").convert("RGBA").crop((107, 226, 411, 578))
    war.alpha_composite(clean, SHUT_AT)
    syms = [p for p in ("blast", "storm", "bolt", "shield", "repair", "rain", "seal", "skull") if (ROOT / f"assets/ui/reels/sym_{p}.png").exists()]
    for k in range(9):
        x, y, w, h = slots[f"reel_{k}"]
        s = Image.open(ROOT / f"assets/ui/reels/sym_{syms[(k * 2 + k // 3) % len(syms)]}.png").convert("RGBA")
        war.alpha_composite(s, (x + (w - s.width) // 2, y + (h - s.height) // 2))

    def frame(i, a, b, st_i):
        """i = klatka rolety albo None; a, b = (panel, tabliczka) przed i po"""
        base, bd, word, col = (a, "calm", "PRZERWA", "#e8c98a") if (i is None and st_i is None) or (i is not None and i < SWAP) else (b, "battle", "WALKA", "#f3d8d8")
        p = base.copy()
        if i is not None:
            p.alpha_composite(shut[i], SHUT_AT)
        p.alpha_composite(badge[bd], BADGE_AT)
        text(p, (BADGE_AT[0] + 84, BADGE_AT[1] + 34), word, col)
        if st_i is not None and 0 <= st_i < 6:
            p.alpha_composite(st[st_i], STEAM_AT)
        return p

    seq = [(None, None, 700)] + [(i, i - 2 if i >= 2 else None, 70 if i < 2 else 180 if i == SWAP else 90) for i in range(8)]
    ims = [frame(i, calm, war, s) for i, s, _ in seq] + [frame(None, calm, war, 6)]
    crop = [p.crop((0, 130, 519, 700)).convert("RGB") for p in ims]
    cols = Image.new("RGB", (519, 570 * 2))
    cols.paste(crop[4], (0, 0)); cols.paste(crop[-1], (0, 570))
    pal = cols.quantize(200, dither=Image.NONE)
    gif = [c.quantize(palette=pal, dither=Image.NONE) for c in crop]
    gif[0].save(path.with_name("podglad.gif"), save_all=True, append_images=gif[1:], duration=[d for *_, d in seq] + [900], loop=0)

    sh = Image.new("RGBA", (2560, 2540), "#1b1a1d")
    floor = Image.open(shot).convert("RGBA").crop((300, 620, 1400, 900))
    for i in range(8):
        sh.alpha_composite(shut[i], (16 + i * 316, 40)); text(sh, (168 + i * 316, 20), f"roleta {i}" + (" – podmiana" if i == SWAP else ""))
    for i in range(6):
        sh.alpha_composite(st[i], (i % 5 * 446 + 16, 420 + i // 5 * 230)); text(sh, (236 + i % 5 * 446, 410 + i // 5 * 230), f"para {i}")
    sh.paste(floor, (480, 650)); sh.alpha_composite(st[2], (490, 660))
    for k, n in enumerate(("battle", "calm")):
        sh.alpha_composite(badge[n], (960, 660 + k * 80))
        sh.alpha_composite(badge[n].resize((504, 168), Image.NEAREST), (1610, 650 + k * 180))
        q = badge[n].copy(); text(q, (84, 34), "WALKA" if k == 0 else "PRZERWA", "#f3d8d8" if k == 0 else "#e8c98a")
        sh.alpha_composite(q, (1150, 660 + k * 80))
    for k, j in enumerate((0, 1, 2, 3, 5, 6, 7, 9)):
        sh.paste(crop[j].resize((519, 570)), (16 + k % 4 * 630, 1040 + k // 4 * 740))
        text(sh, (270 + k % 4 * 630, 1025 + k // 4 * 740), ["przed", "k. 0", "k. 1", "k. 2 uderzenie", "k. 4 podmiana", "k. 5", "k. 6", "po"][k])
    sh.convert("RGB").save(path)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    names = json.loads((raw / "data.json").read_text())
    shut, st = shutter(raw, names), steam()
    badge = {}
    for n in ("battle", "calm"):
        rgb, al = draw(raw, n, names[n])
        badge[n] = image(np.dstack([rgb, al]))
        badge[n].save(OUT / f"reel_mode_swap_badge_{n}.png")
    strip(shut).save(OUT / "reel_mode_swap_shutter.png")
    strip(st).save(OUT / "reel_mode_swap_steam.png")
    print("roleta", shut[0].size, "para", st[0].size, "tabliczka", badge["calm"].size)
    if len(sys.argv) > 3:
        preview(shut, st, badge, Path(sys.argv[2]), Path(sys.argv[3]))
