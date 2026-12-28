#!/usr/bin/env python3
"""Boss 2 (golem-piec): malowanie klatek z render.mjs, dym, iskry, popiół → taśmy PNG w assets/anim/boss/<id>/, SpriteFrames
i sprite spoczynkowy. Użycie: pack.py <raw> <katalog wyników> <id> [--tylko=idle0,walk3 | --tasmy=walk,die]. Barwy zmierzone na ilustracji autora."""
import json
import sys
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np

SRC = Path(__file__).resolve().parents[2] / "transitions/paint.py"
_ns = {"__name__": "paint_lib", "__file__": str(SRC)}
exec(compile(SRC.read_text().rsplit("\nmain()", 1)[0], str(SRC), "exec"), _ns)  # same pędzle, bez main()
P = SimpleNamespace(**_ns)

W, H, SCALE, FEET = 1200, 1000, 0.405, (640, 938)  # feet przed odbiciem
STILL_H = 108  # sprite spoczynkowy; BossFigure powiększa ×2,5 → 270 px na sali
BODY_H = 850  # wzrost lalki bez dymu (idle0), px renderu
TAPES = {  # klatki, fps, pętla, tiki, hit_frame
    "idle": (8, 6, True, None, None), "walk": (16, 8.8, True, None, None),
    "attack": (14, 18, True, [2] * 8 + [1] * 6, 8), "hit": (4, 12, False, [1, 1, 1, 1], 0),
    "die": (14, 10, False, [1] * 13 + [2], 7),
    "charge": (8, 10, True, None, None), "vent": (14, 10, True, None, 2)}  # umiejętność: prowadzi je scripts/ui/boss_fx/iron_stoker.gd
RAMP = [(0, (16, 10, 14)), (40, (40, 25, 32)), (80, (72, 40, 48)), (125, (106, 62, 66)), (175, (148, 95, 91)), (255, (212, 166, 148))]
SMOKE_D, SMOKE_L, STEAM = (31, 19, 25), (98, 44, 46), (150, 92, 90)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)


def rd(raw, k, n):
    return cv2.imread(str(raw / f"{k}_{n}.png"), cv2.IMREAD_UNCHANGED).astype(np.float32)


def body(raw, n):
    lit, glow, dep = rd(raw, "lit", n), rd(raw, "glow", n)[..., 2] / 255, rd(raw, "depth", n)
    a = lit[..., 3] / 255
    rgb = lit[..., 2::-1].copy()
    d = (dep[..., 2] + dep[..., 1] / 255) * 1200 / 255 + 400
    k = P.blur(a, 13) + 1e-4
    near = P.blur(d * a, 13) / k
    ao = np.clip((d - near - 6) / 90, 0, 1) * a
    rgb *= (1 - 0.42 * ao)[..., None]
    lum = rgb @ np.float32([.3, .55, .15])
    xs = [r[0] for r in RAMP]
    tone = np.stack([np.interp(lum * .88, xs, [r[1][c] for r in RAMP]) for c in range(3)], 2).astype(np.float32)
    rgb = tone * .76 + rgb * .24 * .8
    e = ss(.02, .2, glow)[..., None]
    rgb = rgb * (1 - e) + lit[..., 2::-1] * e
    solid = (a > .95).astype(np.float32)
    ink = solid[..., None]
    fill = np.stack([P.blur(rgb[..., c] * solid, 6) for c in range(3)], 2) / (P.blur(solid, 6)[..., None] + 1e-3)
    return rgb * ink + fill * (1 - ink), a, glow


def paint(rgb, a, glow):
    f = lambda cell, seed: P.noise(H, W, cell, seed)
    ax = (f(30, 1) * .6 + f(9, 2) * .5 + f(4, 3) * .35) * 1.9
    ay = (f(30, 4) * .6 + f(9, 5) * .5 + f(4, 6) * .35) * 1.9
    wob = lambda m: cv2.remap(m.astype(np.float32), XX + ax, YY + ay, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    art, al = P.blur(wob(rgb), 1.3), P.blur(wob(a), 1.7)
    art = P.kuwahara(art, 7, 6.0)
    u, v = P.flow(P.blur(art.mean(2), 2.2), 7)
    art = P.smear(art, u, v, 6, 1.4)
    lum = P.blur(art.mean(2), 1.0)
    flat = P.blur(P.masses(lum, P.smear(f(60, 41) * .13 + f(20, 42) * .12, u, v, 8, 2.0)), 1.1)
    art = art * np.clip((lum * .4 + flat * .6 + 1) / (lum + 1), .55, 1.6)[..., None]
    bloom = P.blur(glow, 26) * 95 + P.blur(glow, 9) * 60  # łuna żaru na żelazie
    return art + bloom[..., None] * np.float32([1, .3, .16]), al


def puff(cx, cy, r, seed):
    n = .6 * NOISE(seed, 34) + .4 * NOISE(seed + 1, 13)
    d = np.hypot((XX - cx) / r, (YY - cy) / (r * .86)) + n * .17
    return 1 - ss(.45, 1.05, d), ss(-.9, .9, (YY - cy) / r * .8 - (XX - cx) / r * .3 + n * .3)


_cache = {}


def NOISE(seed, cell):
    if (seed, cell) not in _cache:
        _cache[seed, cell] = P.noise(H, W, cell, seed).astype(np.float32)
    return _cache[seed, cell]


def over(rgb, a, col, m):
    out = m + a * (1 - m)
    return (np.float32(col) * m[..., None] + rgb * (a * (1 - m))[..., None]) / np.maximum(out, 1e-4)[..., None], out


def smoke(rgb, a, mouth, u, power, back):
    """Kłęby z komina: K faz w pętli, wstecz do marszu; gęste przy wylocie, rzedną przed krawędzią kadru."""
    K = 7
    for k in sorted(range(K), key=lambda k: -((k / K + u) % 1)):
        g = (k / K + u) % 1
        cx = mouth[0] + 8 + back * (g ** 1.25) * 1.0 + 10 * np.sin(k * 2.1)
        cy = mouth[1] + 4 - 78 * g ** .75
        m, low = puff(cx, cy, (24 + 40 * g) * (.8 + .3 * power), 60 + 2 * k)
        m = m * ss(0, .1, g) * (1 - ss(.45, 1, g)) * min(1, .9 * power)
        col = np.float32(SMOKE_D) + (np.float32(SMOKE_L) - np.float32(SMOKE_D)) * (low * (1 - .55 * g))[..., None]
        rgb, a = over(rgb, a, col, m)
    return rgb, a


def steam(rgb, a, x, y, g, r, k):
    """Kłąb pary przy biodrze / kole (jak na ilustracji), tylko cienka mgła na postaci."""
    m, low = puff(x + 26 * g, y - 60 * g, r * (.6 + .7 * g), 90 + 2 * k)
    m = m * .42 * np.sin(np.pi * np.clip(g, 0, 1)) * (.35 + .65 * a)
    return over(rgb, a, np.float32(STEAM) * (.75 + .3 * (1 - low))[..., None], m)


def sparks(rgb, a, x, y, age, n, seed, spread):
    r = np.random.default_rng(seed)
    lay = np.zeros((H, W), np.float32)
    for _ in range(n):
        ang, sp = r.uniform(*spread), r.uniform(.35, 1)
        vx, vy = np.cos(ang) * sp * 260, np.sin(ang) * sp * 260
        p = lambda t: (int(x + vx * t), int(y + vy * t + 210 * t * t))
        one = np.zeros((H, W), np.float32)
        cv2.line(one, p(age), p(max(0, age - r.uniform(.02, .09))), float(r.uniform(.45, 1)), int(r.integers(4, 11)), cv2.LINE_AA)
        lay = np.maximum(lay, one)
    lay = np.maximum(P.blur(lay, 2.6), P.blur(lay, 9) * .7) * (1 - ss(.55, 1.15, age))
    rgb, a = over(rgb, a, np.float32((236, 104, 48)), np.clip(lay * 1.1, 0, 1))
    return rgb, a


def frame(raw, meta, tape, i, still=False):
    n, m, cnt = f"{tape}{i}", meta[f"{tape}{i}"], TAPES[tape][0]
    rgb, a = paint(*body(raw, n))
    u = i / cnt
    power = {"idle": .8, "walk": 1.0, "attack": 1.25, "hit": 1.1, "charge": 1.3, "vent": 1.15}.get(tape, max(0.0, 1.2 - u * 1.5))
    if tape == "die" and i >= 10:  # stygnie i kruszy się od góry w popiół
        t = (i - 9) / 5
        no = .75 * NOISE(7, 70) + .3 * NOISE(8, 24)
        top = np.nonzero(a.max(1) > .3)[0][0]
        lv = ss(0, 1, (YY - top) / max(1, FEET[1] - top)) + no * .16
        edge = t * 1.35 - .15
        keep = ss(edge - .08, edge + .12, lv)
        ember = np.exp(-((lv - edge - .1) / .1) ** 2) * a * .5
        rgb = rgb * (1 - .8 * ember[..., None]) + np.float32((214, 78, 40)) * .8 * ember[..., None]
        a = a * keep
        pile = 1 - ss(.55, 1.0, np.hypot((XX - FEET[0] + 20) / (300 * min(1, t + .3)), (YY - FEET[1] + 4) / 46) + no * .14)
        rgb, a = over(rgb, a, np.float32((58, 38, 42)) * (1 + .3 * no)[..., None], pile * ss(0, .5, t) * (1 - ss(.75, 1.02, t) * .75))
    if power > .05:
        phase = {"idle": u, "walk": u * 2 % 1, "attack": u * 2 % 1, "hit": .2 + u * .3, "die": u * 1.6 % 1,
                 "charge": u, "vent": (i - 4) / 8 % 1}[tape]
        rgb, a = smoke(rgb, a, m["mouth"], phase, power, {"walk": 150, "attack": 60}.get(tape, 70))
    if tape in ("idle", "walk"):
        for k, (x, y, r) in enumerate([(530, 640, 62), (800, 600, 78)]):
            rgb, a = steam(rgb, a, x, y, (u + k * .5) % 1, r, k)
    if tape == "walk":  # pył spod buta po każdym stąpnięciu
        for foot, off in (("footL", 0), ("footR", .5)):
            g = ((u + off) % 1) / .3
            if g < 1:
                for s in (-1, 1):
                    p, _ = puff(m[foot][0] + s * (70 + 55 * g), FEET[1] - 8 - 16 * g, 20 + 30 * g, 120 + s)
                    rgb, a = over(rgb, a, (74, 45, 48), p * .55 * (1 - g))
    if tape == "attack" and i >= 8:
        g = (i - 8) / 6
        for j, w in enumerate(("wheelL", "wheelR")):
            x, y = meta["attack8"][w]
            for s in (-1, 1):
                p, _ = puff(x + s * (30 + 110 * g ** .6), y + 40 - 34 * g, 40 + 46 * g, 130 + s + 4 * j)
                rgb, a = over(rgb, a, (120, 66, 62), p * .85 * (1 - g) ** 1.2)
            rgb, a = sparks(rgb, a, x, y + 30, .22 + g, 16, 5 + j, (-2.9, -.25))
        rgb, a = sparks(rgb, a, *m["grate"], .25 + g, 14, 9, (-3.3, -.9))
    if tape == "hit":
        rgb, a = sparks(rgb, a, *m["grate"], .22 + .22 * i, 18, 21, (-2.6, .3))
    if tape == "die":
        if i in (2, 3, 4, 5):
            rgb, a = sparks(rgb, a, *m["grate"], (i - 1) * .22, 26, 31, (-3.0, -.1))
        if 7 <= i <= 12:
            g = (i - 6) / 7
            for s in (-1, -.4, .4, 1):
                p, _ = puff(FEET[0] - 30 + s * (190 + 130 * g), FEET[1] - 14 - 44 * g, 54 + 54 * g, 150 + int(s * 5))
                rgb, a = over(rgb, a, (72, 46, 49), p * .75 * (1 - g))
    soft = np.minimum.reduce([ss(0, 40, XX), ss(0, 40, W - 1 - XX), ss(0, 50, YY), ss(0, 16, H - 1 - YY)])
    a = np.clip(a, 0, 1) * soft
    im = np.dstack([np.clip(rgb, 0, 255) * a[..., None], a * 255])[:, ::-1]  # odbicie: postać patrzy w prawo jak stwory
    size = (round(W * SCALE), round(H * SCALE))
    im = cv2.resize(im, size, interpolation=cv2.INTER_AREA)
    al = im[..., 3:]
    im[..., :3] = np.where(al > .5, im[..., :3] / np.maximum(al, .5) * 255, 0)
    im = np.clip(im + .5, 0, 255).astype(np.uint8)
    im[im[..., 3] < 3] = 0
    return im


def save(path, im):
    cv2.imwrite(str(path), im[..., [2, 1, 0, 3]], [cv2.IMWRITE_PNG_COMPRESSION, 9])


def main():
    raw, out, bid = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
    out.mkdir(parents=True, exist_ok=True)
    cv2.setNumThreads(2)
    meta = json.loads((raw / "meta.json").read_text())
    only = [v[8:].split(",") for v in sys.argv[4:] if v.startswith("--tasmy=")]
    if len(sys.argv) > 4 and not only:
        for n in sys.argv[4].split("=")[1].split(","):
            t = n.rstrip("0123456789")
            save(out / f"{n}.png", frame(raw, meta, t, int(n[len(t):])))
        return
    for t, spec in TAPES.items():
        if only and t not in only[0]:
            continue
        save(out / f"{bid}_{t}.png", np.hstack([frame(raw, meta, t, i) for i in range(spec[0])]))
        print(t, spec[0], flush=True)
    im = cv2.imread(str(out / f"{bid}_idle.png"), cv2.IMREAD_UNCHANGED)[:, :round(W * SCALE), [2, 1, 0, 3]]
    y0, x0 = round((FEET[1] - BODY_H) * SCALE), round((W - FEET[0]) * SCALE)
    im = im[y0:round(FEET[1] * SCALE), x0 - 206:x0 + 206]  # sprite spoczynkowy: bez dymu ponad kominem, stopy na środku
    k = STILL_H / im.shape[0]
    pre = im[..., :3] * (im[..., 3:] / 255.0)
    small = cv2.resize(np.dstack([pre, im[..., 3].astype(float)]), (round(412 * k), STILL_H), interpolation=cv2.INTER_AREA)
    small[..., :3] = small[..., :3] / np.maximum(small[..., 3:], 1) * 255
    save(Path(__file__).resolve().parents[5] / "assets/sprites/v3/cellar" / f"{bid}.png", np.clip(small + .5, 0, 255).astype(np.uint8))
    tres(out / f"{bid}.tres", bid)


def tres(path, bid):
    w, h = round(W * SCALE), round(H * SCALE)
    n = sum(s[0] for s in TAPES.values())
    head = [f'[gd_resource type="SpriteFrames" load_steps={n + len(TAPES) + 1} format=3]', ""]
    head += [f'[ext_resource type="Texture2D" path="res://assets/anim/boss/iron_stoker/{bid}_{t}.png" id="{k}"]'
             for k, t in enumerate(TAPES, 1)]
    subs, anims, j = [], [], 0
    for k, (t, (cnt, fps, loop, dur, _hit)) in enumerate(TAPES.items(), 1):
        fr = []
        for i in range(cnt):
            j += 1
            subs += ["", f'[sub_resource type="AtlasTexture" id="A{j}"]', f'atlas = ExtResource("{k}")',
                     f"region = Rect2({i * w}, 0, {w}, {h})", "filter_clip = true"]
            fr.append('{\n"duration": %.1f,\n"texture": SubResource("A%d")\n}' % ((dur or [1] * cnt)[i], j))
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %.1f\n}' % (", ".join(fr), str(loop).lower(), bid, t, fps))
    path.write_text("\n".join(head + subs + ["", "[resource]", "animations = [" + ", ".join(anims) + "]", ""]))


main()
