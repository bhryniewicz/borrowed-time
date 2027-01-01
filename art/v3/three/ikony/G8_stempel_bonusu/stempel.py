#!/usr/bin/env python3
"""Symbol BONUSU na bębnach = odcisk „UNDEVIL INC.” (wariant A z G7_bonus; decyzja autora 01.01.2027) – id i klucz logiki
zostają `skull`. Poprzednia czaszka: art/v3/archiwum_symbol_bonusu_czaszka/.

Wyjście (tylko ten symbol):
  assets/ui/reels/sym_skull.png                    odcisk 84×84, na bębnie rysowany 1:1 (ReelGrid.SYM_FIT)
  assets/anim/reels_winfx/sym/skull_{glow,halo,splat,tool}.png   części pokazu wygranej (ReelWinFxSym): żar liter, poświata,
                                                   rozbryzg tuszu (R = kolejność, A = pokrycie), stempel
  assets/anim/reels/reel_idle_skull.png            spoczynek: tusz wysycha i nabiera barwy, po skosie biegnie mokry błysk
  assets/anim/reels/reel_win_skull[_big][_over].png  wygrana: stempel spada (klatka 9), rozbryzg, żar liter
  assets/anim/reels/reels.tres, data/assets.json   punktowo: tylko animacje i wpisy tego symbolu
Czasy i liczba klatek jak u czaszki. Użycie (z katalogu repo): python3 -B art/v3/three/ikony/G8_stempel_bonusu/stempel.py
potem: import Godota (flock).
"""
import json
import math
import re
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
sys.path[:0] = [str(HERE.parent / "G7_bonus"), str(ROOT / "art/anim_v3")]
import buduj as G  # noqa: E402
import reels_win as R  # noqa: E402

TOK = {k: np.array(v, np.uint8) for k, v in G.gi.TOK.items()}
K, N = G.K, G.N
UI = ROOT / "assets/ui/reels/sym_skull.png"
FX = ROOT / "assets/anim/reels_winfx/sym"
STRIPS = ROOT / "assets/anim/reels"
MANIFEST = ROOT / "data/assets.json"
TRES = STRIPS / "reels.tres"
W, H, AX, AY = R.CAN_W, R.CAN_H, int(R.ANCHOR[0]), int(R.ANCHOR[1])
CELL = (79, 90)  # okno pola w px taśmy (skala 519/869)
HIT = 9
SRC = "art/v3/three/ikony/G8_stempel_bonusu/stempel.py (01.01.2027 – odcisk UNDEVIL INC. zamiast czaszki)"


# --- odcisk ---
def inc(x, y, h, t, gap):
    """„INC.” grubym krojem bez szablonowych przerw (Black Ops One zlewa się przy tej wysokości) → (maska, prawy brzeg)."""
    m = [G.rect(x, y, x + t, y + h)]
    x += t + gap
    w = h * .82
    m += [G.rect(x, y, x + t, y + h), G.rect(x + w - t, y, x + w, y + h),
          G.us._poly([((x + a) * K, (y + b) * K) for a, b in ((0, 0), (t, 0), (w, h), (w - t, h))], G.F, G.F)]
    x += w + gap
    w = h * .72
    m += [G.rect(x, y, x + t, y + h), G.rect(x, y, x + w, y + t * .9), G.rect(x, y + h - t * .9, x + w, y + h)]
    x += w + gap * .8
    m.append(G.rect(x, y + h - t, x + t, y + h))
    return np.max(m, 0), x + t


def sign():
    x0 = 76.5 - inc(0, 0, 10.6, 2.9, 1.7)[1]
    m = [G.frame(3, 21.5, 81, 62.5, 2.6), G.text("UNDEVIL", 7.5, 26, 76.5, 44.5, 30),
         G.rect(7.5, 48.4, x0 - 3, 52.4), G.rect(7.5, 54.8, x0 - 3, 57), inc(x0, 47.4, 10.6, 2.9, 1.7)[0]]
    return G.tilt(np.max(m, 0), 7, .86)


RED = ["scab-dark", "scab", "blood", "alarm"]


def is_tok(a, n):
    return (a[..., :3] == TOK[n]).all(-1) & (a[..., 3] > 0)


def step(a, m, d):
    """Piksele maski o `d` stopni w rampie tuszu (obrys zostaje)."""
    out = a.copy()
    for i, n in enumerate(RED):
        out[m & is_tok(a, n), :3] = TOK[RED[min(max(i + d, 1), 3)]]
    return out


# --- części pokazu wygranej ---
def parts(sym):
    ink = np.max([is_tok(sym, n) for n in RED], 0)
    save = lambda a, n: Image.fromarray(a).save(FX / ("skull_%s.png" % n), optimize=True)  # noqa: E731
    white = np.full((N, N), 255, np.uint8)
    glow = (ink * 255).astype(np.uint8)
    save(np.dstack([white, glow]), "glow")
    pad = np.pad(ink.astype(np.float32), 8)
    halo = np.clip(cv2.GaussianBlur(pad, (0, 0), 4.5) * .9 + cv2.GaussianBlur(pad, (0, 0), 1.6) * .5, 0, 1)
    save(np.dstack([np.full((100, 100), 255, np.uint8), (halo * 255).astype(np.uint8)]), "halo")
    # rozbryzg: krople i języki tuszu wokół ramki, od krawędzi na zewnątrz
    rng, s, n = np.random.default_rng(12), 4, 92
    c, cov, order = n * s / 2, np.zeros((n * s, n * s), np.float32), np.ones((n * s, n * s), np.float32)
    a7 = math.radians(7)
    for i in range(46):
        th = 2 * math.pi * (i + rng.uniform(-.4, .4)) / 46
        d = np.array([math.cos(th), math.sin(th)])
        e = min(32 / max(1e-3, abs(d[0])), 17 / max(1e-3, abs(d[1])))  # brzeg ramki w tym kierunku
        o = np.array([[math.cos(a7), math.sin(a7)], [-math.sin(a7), math.cos(a7)]])
        reach, r = rng.uniform(2, 20) * (1.25 if abs(d[1]) > .5 else .6), rng.uniform(1.0, 2.6)
        for q in np.linspace(0, 1, 7):
            if .45 < q < .8 and i % 3:
                continue  # oderwana kropla
            p = (o @ (d * (e + reach * q))) * s + c
            rad = r * (1 - .6 * q if q < .5 else .9) * s
            m = np.zeros_like(cov)
            cv2.circle(m, (int(p[0]), int(p[1])), max(2, int(rad)), 1, -1)
            order = np.where(m > 0, np.minimum(order, .05 + .9 * q), order)
            cov = np.maximum(cov, m)
    cov = cv2.resize(cov, (n, n), interpolation=cv2.INTER_AREA)
    order = cv2.resize(order, (n, n), interpolation=cv2.INTER_AREA)
    body = cv2.morphologyEx(np.pad((sym[..., 3] > 0).astype(np.uint8), 4), cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    cov *= 1 - body  # odcisk zostaje czytelny
    o8 = (order * 255).astype(np.uint8)
    splat = np.dstack([o8, o8, o8, (cov * 255).astype(np.uint8)])
    save(splat, "splat")
    # stempel firmy (ten sam, co wejście do poziomu), 66 px szerokości, tokeny palety
    t = Image.open(ROOT / "assets/ui/stamp/undevil_stamp_tool.png").convert("RGBA")
    t = t.crop(t.getbbox())
    t = np.asarray(t.resize((64, round(64 * t.height / t.width)), Image.LANCZOS)).astype(np.float32)
    on = t[..., 3] > 128
    names = ["void-2", "panel", "ash-light", "flesh-dark", "scab-deep", "scab-dark", "scab", "blood", "alarm"]
    pal = np.array([TOK[n] for n in names], np.float32)
    rgb = np.clip(t[..., :3] * 1.35, 0, 255)
    q = pal[((rgb[:, :, None] - pal) ** 2 * np.array([.30, .59, .11])).sum(-1).argmin(-1)]
    tool = np.zeros((t.shape[0] + 2, 66, 4), np.uint8)
    tool[1:-1, 1:-1][on] = np.dstack([q, np.full(on.shape, 255)])[on]
    ring = (cv2.dilate((tool[..., 3] > 0).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0) & (tool[..., 3] == 0)
    tool[ring] = (*TOK["void"], 255)
    save(tool, "tool")
    return glow, halo, splat, tool


# --- taśmy ---
def canvas(a, dx=0, dy=0):
    out = np.zeros((H, W, 4), np.uint8)
    h, w = a.shape[:2]
    out[AY - h // 2 + dy:AY - h // 2 + dy + h, AX - w // 2 + dx:AX - w // 2 + dx + w] = a
    return out


def idle(sym):
    """[(klatka, tiki 0,01 s)] – 19 klatek, 6,5 s."""
    blot = G.us.fbm(N, N, 26, 41)
    blot = (blot - blot.min()) / np.ptp(blot)
    every = np.ones((N, N), bool)
    seq = [(sym, 360)]
    for lim in (.38, .44, .50, .56, .56, .50, .44, .38):  # tusz wysycha plamami i wraca
        seq.append((step(sym, every & (blot < lim), -1), 18))
    yy, xx = np.mgrid[0:N, 0:N]
    d = xx - .5 * yy
    for i in range(10):  # mokry błysk po skosie
        p = -50 + i * 15.5
        b = step(sym, np.abs(d - p) < 9, 1)
        b[(np.abs(d - p) < 3) & is_tok(b, "alarm"), :3] = TOK["bone-shade"]
        seq.append((b, 6))
    rest = 650 - sum(t for _, t in seq)
    return [(canvas(seq[0][0]), 360 + rest)] + [(canvas(b), t) for b, t in seq[1:]]


def over(dst, src):
    a = src[..., 3:4]
    dst[:] = src + dst * (1 - a)


def pm(a):
    a = a.astype(np.float32) / 255
    a[..., :3] *= a[..., 3:4]
    return a


def warp(p, sx, sy, rot=0., dx=0., dy=0.):
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    m = np.array([[c * sx, -s * sy], [s * sx, c * sy]])
    o = np.array([AX - .5, AY - .5])
    t = o + [dx, dy] - m @ o
    return cv2.warpAffine(p, np.float32(np.hstack([m, t[:, None]])), (W, H), flags=cv2.INTER_LINEAR)


def tint(mask, name, k):
    m = np.clip(mask * k, 0, 1)[..., None].astype(np.float32)
    return np.concatenate([m * (TOK[name] / 255).astype(np.float32), m], -1)


def ease(u, a, b):
    t = min(1., max(0., (u - a) / (b - a)))
    return t * t * (3 - 2 * t)


def win(sym, pt, big):
    glow, halo, splat, tool = pt
    cell = np.zeros((H, W), np.float32)
    x, y = AX - CELL[0] // 2, AY - CELL[1] // 2
    cell[y:y + CELL[1], x:x + CELL[0]] = 1
    base, g = pm(canvas(sym)), canvas(np.dstack([glow] * 4))[..., 3] / 255.
    ha, sp = canvas(np.dstack([(halo * 255).astype(np.uint8)] * 4))[..., 3] / 255., canvas(splat) / 255.
    th, amp = tool.shape[0], 1.4 if big else 1.
    out = [canvas(sym)]
    for f in range(1, R.NFR):
        t = (f - HIT) / R.FPS
        end = 1 - ease(f, 50, 58)
        im = tint(cell, "void-deep", .55 * ease(f, 0, 5) * end)
        hit = math.exp(-max(0, t) / .09) if t >= 0 else 0.
        if t >= 0:
            rv = 1 - math.exp(-t / .05)
            over(im, tint(sp[..., 3] * (sp[..., 0] <= rv), "blood" if t < .3 else "scab", end * (1 - .7 * ease(t, .25, .9))))
            over(im, tint(ha * cell, "alarm", (.25 + .55 * math.exp(-t / .3)) * end))
        sx, sy = 1 + .14 * amp * hit, 1 - .10 * amp * hit
        rot = 3 * amp * math.sin(t * 40) * math.exp(-t / .12) if t > 0 else 0.
        over(im, warp(base, sx, sy, rot))
        if t >= 0:
            k = (.55 + .45 * math.sin(t * 9) ** 2) * end
            over(im, warp(tint(g, "bone-shade" if t < .1 else "alarm", k), sx, sy, rot))
        lift = ease(f, 3, HIT) if t < 0 else 1 - ease(t, .10, .30)  # stempel nad polem → na polu → w górę
        if f >= 3 and lift > .01:
            ty = int(round(20 - th / 2 - (1 - lift ** (2 if t < 0 else 1)) * 96))
            tl = pm(canvas(tool, 0, ty))
            over(im, tl)
        im *= cell[..., None]
        out.append(quant(im))
    out[-1] = canvas(sym)
    return out


def quant(im):
    a = im[..., 3:4]
    rgb = np.where(a > 1e-3, im[..., :3] / np.maximum(a, 1e-3), 0)
    return (np.clip(np.concatenate([rgb, a], -1), 0, 1) * 255 + .5).astype(np.uint8)


def spray(big):
    """Nakładka nad polami: krople tuszu spod gumy (51 klatek: 9 tików pustych, potem po jednym)."""
    rng, s = np.random.default_rng(5), 4
    ps = [(rng.uniform(-30, 30), 14., (rng.uniform(-1, 1)) * 330, -rng.uniform(60, 420), rng.uniform(1.4, 3.6), rng.uniform(.35, .95),
           ("alarm", "blood", "blood", "scab")[i % 4]) for i in range(70 if big else 40)]
    out = [np.zeros((H, W, 4), np.uint8)]
    for f in range(50):
        t, im = f / R.FPS, np.zeros((H * 2, W * 2, 4), np.uint8)
        for x, y, vx, vy, r, life, c in ps:
            if t >= life:
                continue
            px, py = AX + x + vx * t, AY + y + vy * t + 450 * t * t
            vv = np.array([vx, vy + 900 * t])
            q = vv / (np.linalg.norm(vv) + 1e-6) * min(7., np.linalg.norm(vv) * .018)
            rad = max(1, int(round(r * 2 * (1 - .5 * t / life))))
            p0, p1 = (int(px * 2), int(py * 2)), (int((px - q[0]) * 2), int((py - q[1]) * 2))
            for add, col in ((2, "void"), (0, c)):
                cv2.line(im, p0, p1, (*[int(v) for v in TOK[col]], 255), rad + add, cv2.LINE_8)
        sm = cv2.resize(quant_pm(im), (W, H), interpolation=cv2.INTER_AREA)
        out.append(quant(sm))
    out[-1] = np.zeros((H, W, 4), np.uint8)
    return out


def quant_pm(im):
    a = im.astype(np.float32) / 255
    a[..., :3] *= a[..., 3:4]
    return a


# --- zapis punktowy ---
def patch_tres(anims):
    """Podmienia w reels.tres tylko animacje z `anims` {nazwa: [(region, margin)]} (czasy, pętla i tempo bez zmian)."""
    t = TRES.read_text()
    for name, regs in anims.items():
        ext = re.search(r'path="res://assets/anim/reels/reel_%s\.png" id="([^"]+)"' % name, t).group(1)
        i = t.index('"name": &"%s"' % name)
        b = t.rindex('"frames": [', 0, i)
        block = t[b:i]
        used = re.findall(r'SubResource\("([^"]+)"\)', block)
        assert len(used) == len(regs), (name, len(used), len(regs))
        ids, new, subs = {}, [], []
        pre = "stampb" if "stamp_%s_0" % name in used else "stamp"  # ponowne uruchomienie: inne id niż podmieniane
        for reg in regs:
            if reg not in ids:
                ids[reg] = "%s_%s_%d" % (pre, name, len(ids))
                subs.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("%s")\nregion = Rect2(%s)\nmargin = Rect2(%s)\n\n'
                            % (ids[reg], ext, *[", ".join(str(int(v)) for v in r) for r in reg]))
            new.append(ids[reg])
        it = iter(new)
        t = t[:b] + re.sub(r'SubResource\("[^"]+"\)', lambda _m: 'SubResource("%s")' % next(it), block) + t[i:]
        for u in set(used):
            assert 'SubResource("%s")' % u not in t, u
            t = re.sub(r'\[sub_resource type="AtlasTexture" id="%s"\]\n(?:[^\[\n][^\n]*\n)+\n' % re.escape(u), "", t)
        k = t.index("[resource]")
        t = t[:k] + "".join(subs) + t[k:]
    n = t.count("[ext_resource") + t.count("[sub_resource") + 1
    TRES.write_text(re.sub(r"load_steps=\d+", "load_steps=%d" % n, t, count=1))


def patch_manifest(edit, drop, add_after):
    """Wpisy data/assets.json na tekście: `edit` {id: funkcja}, `drop` {stare id: nowy wpis}, `add_after` [(id, wpis)]."""
    raw = MANIFEST.read_text(encoding="utf-8")

    def span(i_):
        k = raw.index('"id": "%s"' % i_)
        return raw.rindex("    {", 0, k), raw.index("\n    }", k) + 6
    dump = lambda e: "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))  # noqa: E731
    for i_, fn in edit.items():
        a, b = span(i_)
        raw = raw[:a] + dump(fn(json.loads(raw[a:b]))) + raw[b:]
    for old, e in drop.items():
        if '"id": "%s"' % old in raw:
            a, b = span(old)
        else:
            a, b = span(e["id"])
        raw = raw[:a] + dump(e) + raw[b:]
    for after, e in add_after:
        if '"id": "%s"' % e["id"] in raw:
            a, b = span(e["id"])
            raw = raw[:a] + dump(e) + raw[b:]
        else:
            b = span(after)[1]
            raw = raw[:b] + ",\n" + dump(e) + raw[b:]
    json.loads(raw)
    MANIFEST.write_text(raw, encoding="utf-8")


def part_entry(name, size, anchor, blend, tint_, note, **kw):
    return dict({"id": "reel_winfx_sym_skull_" + name, "file": "assets/anim/reels_winfx/sym/skull_%s.png" % name,
                 "category": "Animacje", "size": size, "anchor": anchor, "scale": 1, "display_scale": 1, "filter": "linear",
                 "frames": 1, "place": {"space": "screen", "pos": "README wygrane_v2"}, "layer": "winfx", "blend": blend,
                 "tint": tint_, "symbol": "skull", "status": "placeholder", "source": SRC, "note": note}, **kw)


def main():
    img = G.press(Image.new("RGBA", (N, N)), sign(), 41)
    img.save(UI, optimize=True)
    sym = np.asarray(img).copy()
    pt = parts(sym)
    runs = {"idle_skull": [f for f, _ in idle(sym)]}
    ticks = [d for _, d in idle(sym)]
    for s, big in (("", False), ("_big", True)):
        runs["win_skull" + s] = win(sym, pt, big)[:59]
        runs["win_skull%s_over" % s] = spray(big)
    regs = {}
    for name, fr in runs.items():
        atlas, rr = R.pack(fr)
        Image.fromarray(atlas, "RGBA").save(STRIPS / ("reel_%s.png" % name), optimize=True)
        regs[name] = [tuple(tuple(r) for r in q) for q in rr]
    patch_tres(regs)
    t = TRES.read_text()
    i = t.index('"name": &"idle_skull"')
    b = t.rindex('"frames": [', 0, i)
    it = iter(ticks)
    TRES.write_text(t[:b] + re.sub(r'"duration": [\d.]+', lambda _m: '"duration": %.1f' % next(it), t[b:i]) + t[i:])

    def static(e):
        e.update(size=[N, N], source=SRC, accent="alarm",
                 note="automat 3×3: symbol BONUSU – odcisk firmy UNDEVIL INC. (decyzja autora 01.01.2027; id i klucz logiki `skull` "
                      "bez zmian, czaszka w art/v3/archiwum_symbol_bonusu_czaszka/); środek PNG = środek pola; na bębnie 1:1 "
                      "(ReelGrid.SYM_FIT). accent = nazwa tokena palety (UiAssets.token_color) – barwa efektów linii i reakcji maszyny")
        return e

    def strip(e):
        e["source"] = "v3: " + SRC
        if e["id"] == "reel_idle_skull":
            e["durations"] = ticks
        e["note"] = re.sub(r"hit_frame = [^.]*\.", "hit_frame = stempel uderza w pole, rozbryzg tuszu.", e["note"])
        return e
    th = pt[3].shape[0]
    patch_manifest(
        dict({"reel_sym_skull": static}, **{"reel_" + n: strip for n in runs}),
        {"reel_winfx_sym_skull_eyes": part_entry("glow", [84, 84], [42.0, 42.0], "mix", "alarm → bone-shade",
                                                 "odcisk bonusu: żar liter i ramki po uderzeniu stempla; zaczep = środek pola bębna."),
         "reel_winfx_sym_skull_crack": part_entry("splat", [92, 92], [46.0, 46.0], "mix", "scab (tusz) / alarm (żar)",
                                                  "rozbryzg tuszu spod gumy wokół odcisku; R = kolejność odsłaniania 0..1, A = pokrycie "
                                                  "(RGB to dane); zaczep = środek pola bębna.", channels="R=order A=coverage")},
        [("reel_winfx_sym_skull_glow", part_entry("halo", [100, 100], [50.0, 50.0], "add", "alarm",
                                                  "poświata rozżarzonego odcisku; zaczep = środek pola bębna.")),
         ("reel_winfx_sym_skull_splat", part_entry("tool", [66, th], [33.0, float(th)], "mix", "biały (własne barwy)",
                                                   "stempel firmy, który wali w pole przy wygranej; z assets/ui/stamp/undevil_stamp_tool.png "
                                                   "w tokenach palety; zaczep = środek spodu gumy."))])
    for n in ("eyes", "crack"):  # kopie w archiwum
        for s in (".png", ".png.import"):
            (FX / ("skull_" + n + s)).unlink(missing_ok=True)


if __name__ == "__main__":
    main()
