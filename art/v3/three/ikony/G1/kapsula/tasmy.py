#!/usr/bin/env python3
"""Taśmy złapanego demona (symbol `survivor`, 30.12.2026): spoczynek i wygrana z bryły symbolu (../g1.js, capsule),
ruch: ruch.js, podmalówki: scena.js, wykończenie – przepis ikon (art/v3/gen_icons_painted.py) ze stałą skalą i kadrem,
więc klatka spoczynku 0 = assets/ui/reels/sym_survivor.png co do piksela.

Użycie (z katalogu repo; THREE_DIR = pakiet three):
  python3 -B art/v3/three/ikony/G1/kapsula/tasmy.py <roboczy> [--bez-renderu] [--gra]
Arkusze podglądu trafiają do <roboczy>; --gra podmienia assets/anim/reels/reel_{idle,win}_survivor*.png, ich animacje
w reels.tres i pola wpisów w data/assets.json (potem import Godota)."""
import json
import re
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[5]
sys.path[:0] = [str(ROOT / "art/v3"), str(HERE.parents[1]), str(ROOT / "art/anim_v3")]
import gen_icons_painted as G  # noqa: E402
from capsule_ramps import RAMPS as CAPSULE  # noqa: E402

G.RAMPS.update(CAPSULE)
JOB = next(j for j in json.loads((HERE.parent / "g1.json").read_text()) if j["icon"] == "survivor")
RAMP = {**JOB["ramps"], "paper": "g1_fluid_hot", "red": "g1_fluid_hot", "dark": "g1_empty", "grey": "g1_smoke"}
STATIC = ROOT / "assets/ui/reels/sym_survivor.png"
OUT, TRES = ROOT / "assets/anim/reels", ROOT / "assets/anim/reels/reels.tres"
FPS, IDLE_HZ, IDLE_N, IDLE_D = 30, 100, 24, 14
CAN, ANCHOR, SS = (420, 480), (210, 210), G.SS
VIEW_X, VIEW_TOP, PPU = -2.4, 3.2, 1024 / 2.2  # = VIEW w scena.js
T = {"open": 0.10, "fall": 0.23, "hit": 0.50, "shut": 0.80, "calm": 1.90}  # start po rozbłysku cięcia linii (ReelWinFx)
TICKS = 60


def names():
    out = {"idle_survivor": ["rest"] + [f"idle:{i / IDLE_N:.5f}" for i in range(1, IDLE_N)]}
    for b in (0, 1):
        for layer in ("body", "over"):
            key = "win_survivor" + "_big" * b + "_over" * (layer == "over")
            out[key] = [f"win:{f / FPS:.5f}:{b}:{layer}" if f else ("rest" if layer == "body" else None) for f in range(TICKS)]
    return out


def read(raw, name):
    p = [np.asarray(Image.open(raw / f"{name.replace(':', '_')}_{k}.png").convert("RGBA")) for k in ("lum", "id")]
    ids = p[1].astype(int)
    return p[0][..., 0].astype(np.float32) / 255, np.round(ids[..., 0] / 8).astype(np.uint8), np.round(ids[..., 1] / 8).astype(np.uint8), ids[..., 3] > 127


def setup(raw):
    """Ze spoczynku: skala i położenie dokładnie jak w pliku symbolu, zakres światła każdego materiału."""
    lum, ramp, _, on = read(raw, "rest")
    ys, xs = np.where(on)
    x0, y0, w0, h0 = xs.min(), ys.min(), int(np.ptp(xs)) + 1, int(np.ptp(ys)) + 1
    k = min((JOB["box"][0] - 2) / w0, (JOB["box"][1] - 2) / h0)
    w, h = round(w0 * k), round(h0 * k)
    kx, ky = w0 / (w * SS), h0 / (h * SS)  # podmalówka na podpiksel
    cw, ch = JOB["canvas"]
    n = int(lum.shape[0] / max(kx, ky) / SS) // 2 * 2 - 4  # bok siatki klatki w px gry
    px, py = (cw - w) // 2 + ANCHOR[0] - cw // 2, (ch - h) // 2 + ANCHOR[1] - ch // 2  # rysunek na płótnie taśmy
    ox, oy = min(int(x0 / kx / SS), px), min(int(y0 / ky / SS), py)  # ile px kadru w lewo i w górę od rysunku
    span = {}
    for i in np.unique(ramp[on]):
        lo, hi = np.percentile(cv2.resize(lum, None, fx=1, fy=1)[on & (ramp == i)], (1, 99))
        span[int(i)] = (float(lo), float(hi)) if hi - lo > .06 else None
    g = span[G.NAMES.index("green")]
    for q in ("paper", "red", "dark", "grey"):
        span[G.NAMES.index(q)] = g
    M = [np.float32([[kx, 0, x0 - ox * SS * kx + e * kx - .5], [0, ky, y0 - oy * SS * ky + e * ky - .5]]) for e in (0, .5)]
    return dict(M=M, n=n,  # [numery (jak INTER_NEAREST w cv2.resize), światło]
                at=(px - ox, py - oy), span=span)


def paint(a):
    raw, name, S = a
    full = np.zeros((CAN[1], CAN[0], 4), np.uint8)
    if name is None:
        return full
    if name == "rest":  # dokładnie plik symbolu
        ref = np.asarray(Image.open(STATIC).convert("RGBA"))
        h, w = ref.shape[:2]
        full[ANCHOR[1] - h // 2:ANCHOR[1] + h // 2, ANCHOR[0] - w // 2:ANCHOR[0] + w // 2] = ref
        return full
    lum, ramp, part, on = read(raw, name)
    if not on.any():
        return full
    n, size = S["n"], (S["n"] * SS,) * 2
    warp = lambda v, f: cv2.warpAffine(v, S["M"][f], size, flags=f | cv2.WARP_INVERSE_MAP, borderValue=0)  # noqa: E731
    ramp, part, on = warp(ramp, cv2.INTER_NEAREST), warp(part, cv2.INTER_NEAREST), warp(on.astype(np.uint8), cv2.INTER_NEAREST) > 0
    lum = warp(lum, cv2.INTER_LINEAR)
    for i in np.unique(ramp[on]):
        s, m = S["span"].get(int(i)), on & (ramp == i)
        lum[m] = (lum[m] - s[0]) / (s[1] - s[0]) if s else .6
    lum = np.clip(G.kuwahara(np.clip(lum, 0, 1), on, SS), 0, 1)
    pool = lambda v: v.astype(np.float32).reshape(n, SS, n, SS).mean((1, 3))  # noqa: E731
    line = np.zeros(on.shape, bool)
    line[:, 1:] |= (part[:, 1:] != part[:, :-1]) & on[:, 1:] & on[:, :-1]
    line[1:] |= (part[1:] != part[:-1]) & on[1:] & on[:-1]
    line = cv2.dilate(line.astype(np.uint8), np.ones((max(1, round(SS * .8 * JOB["ink"])),) * 2, np.uint8)) > 0
    solid = pool(on) > .5
    cover = np.stack([pool(on & (ramp == i)) for i in range(len(G.NAMES))])
    pick, px = cover.argmax(0), np.zeros((n, n, 3), np.uint8)
    for i in np.unique(pick[solid]):
        t = pool(np.where(ramp == i, lum, 0) * on) / np.maximum(cover[i], 1e-3)
        nm = G.NAMES[i]
        for start, tok in G.RAMPS[RAMP.get(nm, nm)]:
            px[(pick == i) & (t >= start)] = G.color(tok)
    px = G.tidy(px, solid)
    px[solid & (pool(line & on) > .5)] = G.TOK["void"]
    im = np.zeros((n, n, 4), np.uint8)
    im[solid] = np.dstack([px, np.full((n, n), 255, np.uint8)])[solid]
    im[(cv2.dilate(solid.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0) & ~solid] = (*G.TOK["void"], 255)
    if name.endswith("over"):  # ciemny demon i dym nad kamieniem: cienka zielona łuna, żeby sylwetka się odcinała
        dark = solid & np.isin(pick, [G.NAMES.index(q) for q in ("cloth", "wood", "grey")])
        grow = lambda v: cv2.dilate(v.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0  # noqa: E731
        im[grow(grow(dark)) & (im[..., 3] == 0)] = (*G.TOK["grace-dark"], 255)
    x, y = S["at"]
    full[y:y + n, x:x + n] = im
    return full


def tres_patch(anims):
    """Podmiana tylko animacji demona w reels.tres – reszta pliku bajt w bajt."""
    s = TRES.read_text()
    for key, a in anims.items():
        ext = re.search(r'path="res://assets/anim/reels/reel_%s\.png" id="([^"]+)"' % key, s).group(1)
        s = re.sub(r'\[sub_resource type="AtlasTexture" id="[^"]+"\]\natlas = ExtResource\("%s"\)\n(?:[^\[\n].*\n)*\n?' % re.escape(ext), "", s)
        ids, sub = {}, ""
        for r in a["regions"]:
            if r not in ids:
                ids[r] = f"demon_{key}_{len(ids)}"
                sub += '[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("%s")\nregion = Rect2(%d, %d, %d, %d)\n' \
                       'margin = Rect2(%d, %d, %d, %d)\nfilter_clip = true\n\n' % (ids[r], ext, *r[0], *r[1])
        fr = ", ".join('{\n"duration": %s,\n"texture": SubResource("%s")\n}' % (float(d), ids[r]) for r, d in zip(a["regions"], a["durations"]))
        s, n = re.subn(r'"frames": \[(?:(?!"frames").)*?\],\n("loop": \w+,\n"name": &"%s",\n"speed": )[\d.]+' % key,
                       lambda m: f'"frames": [{fr}],\n{m[1]}{float(a["fps"])}', s, flags=re.S)
        assert n == 1, key
        i = s.index("[resource]")
        s = s[:i] + sub + s[i:]
    s = re.sub(r"load_steps=\d+", "load_steps=%d" % (s.count("[ext_resource") + s.count("[sub_resource") + 1), s, count=1)
    TRES.write_text(s)


CATCH = ("kapsuła się otwiera, demon spada z góry w kłębie dymu, plusk zielonej cieczy, pokrywa się zatrzaskuje, kapsuła skacze i świeci; "
         "big: wyżej, drugi skok, więcej kropel i dłuższy blask")
NOTE = "płótno 420x480 px gry, środek okna pola w (210, 210); klatki przycięte w atlas – AtlasTexture.margin odtwarza płótno. "


def manifest(anims):
    p = ROOT / "data/assets.json"
    s = p.read_text()
    for key, a in anims.items():
        i = s.index('"id": "reel_%s"' % key)
        j = s.index("\n    }", i)
        idle, over = key.startswith("idle"), key.endswith("_over")
        hit = None
        if not idle:
            ends = np.cumsum(a["durations"])
            hit = int(np.searchsorted(ends, round(T["hit"] * FPS), side="right"))
        if idle:
            note = NOTE + "Pętla spoczynku (klatka 0 = symbol co do piksela): ciecz faluje, bąbelki idą w górę, demon się kołysze i mruga; start w losowym miejscu pętli. „Ogranicz ruch”: stała klatka 0."
        else:
            note = NOTE + ("Nakładka nad symbolem: demon w locie, dym i krople. " if over else "Pole: kapsuła i demon w cieczy; gra chowa statyczny reel_sym_survivor. ") + \
                "Gra je ReelWinFx (wygrane v2) od trafienia pola: " + CATCH + ". hit_frame = plusk (0,50 s), pokrywa 0,80 s. „Ogranicz ruch”: bez taśmy, symbol z poświatą."
        e = s[i:j]
        for f, v in {"frames": len(a["durations"]), "fps": a["fps"], "durations": a["durations"], "hit_frame": hit,
                     "source": "three.js: art/v3/three/ikony/G1/kapsula/ (tasmy.py)", "note": note}.items():
            pat = r'"%s": (\[[^\]]*\]|"(?:[^"\\]|\\.)*"|[^,\n]+)' % f
            val = json.dumps(v, ensure_ascii=False, indent=2 if isinstance(v, list) else None).replace("\n", "\n      ")
            e, n = re.subn(pat, lambda _m: f'"{f}": {val}', e, count=1)
            assert n == 1, (key, f)
        s = s[:i] + e + s[j:]
    json.loads(s)
    p.write_text(s)


def sheet(frames, path, cols, k=2, box=(110, 90, 310, 270)):
    x0, y0, x1, y1 = box
    w, h = (x1 - x0) * k, (y1 - y0) * k
    im = Image.new("RGB", (w * cols, h * ((len(frames) + cols - 1) // cols)), tuple(int(v) for v in G.TOK["wall-seam"]))
    for i, f in enumerate(frames):
        a = Image.fromarray(f[y0:y1, x0:x1]).resize((w, h), Image.NEAREST)
        im.paste(a, (i % cols * w, i // cols * h), a)
    im.save(path)


def main():
    work, opt = Path(sys.argv[1]).resolve(), set(sys.argv[2:])
    raw, todo = work / "raw", names()
    raw.mkdir(parents=True, exist_ok=True)
    if "--bez-renderu" not in opt:
        (work / "zadania.json").write_text(json.dumps({"T": T, "names": sorted({n for v in todo.values() for n in v if n})}))
        subprocess.run(["node", str(HERE / "render.mjs"), str(raw), str(work / "zadania.json")], check=True)
    S = setup(raw)
    with ProcessPoolExecutor(8) as ex:
        done = {k: list(ex.map(paint, [(raw, n, S) for n in v])) for k, v in todo.items()}
    sheet(done["idle_survivor"], work / "spoczynek.png", 8, 3, (160, 160, 260, 260))
    for b in ("", "_big"):
        both = []
        for lo, hi in zip(done[f"win_survivor{b}"], done[f"win_survivor{b}_over"]):
            c = lo.copy()
            c[hi[..., 3] > 0] = hi[hi[..., 3] > 0]
            both.append(c)
        sheet(both, work / f"wygrana{b}.png", 10)
    if "--gra" not in opt:
        return
    import reels_win as R  # układ atlasu wspólny z resztą taśm
    anims = {}
    for key, fr in done.items():
        idle = key.startswith("idle")
        runs = [(f, IDLE_D) for f in fr] if idle else R._merge_runs(fr)
        atlas, regs = R.pack([f for f, _ in runs])
        Image.fromarray(atlas, "RGBA").save(OUT / f"reel_{key}.png", optimize=True)
        anims[key] = dict(regions=[(tuple(a), tuple(b)) for a, b in regs], durations=[int(d) for _, d in runs], fps=IDLE_HZ if idle else FPS)
        print(key, atlas.shape[1::-1], len(runs), "kl.")
    tres_patch(anims)
    manifest(anims)


if __name__ == "__main__":
    main()
