# Krok 3: klatki z render.mjs -> malowane taśmy PNG gry i sprite statyczny.
# python3 paint.py <katalog raw> <id grafiki> <repo> ; wypisuje dane do data/assets.json
import json
import sys
from pathlib import Path

import cv2
import numpy as np

RAW, ART, REPO = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
SCALE = 0.4  # px taśmy na px ilustracji
STATIC_H = 116  # wysokość sprite'a statycznego (gra mnoży go przez BossFigure.ZOOM)
PAD = 6
meta = json.loads((RAW / "meta.json").read_text())


def kuwahara(u8, r):
    f = u8.astype(np.float32)
    g = f.mean(2)
    k = (r + 1, r + 1)
    best, val = np.full(g.shape, 1e9, np.float32), f.copy()
    for ax_, ay in ((0, 0), (r, 0), (0, r), (r, r)):
        m = cv2.boxFilter(f, -1, k, anchor=(ax_, ay))
        gm = cv2.boxFilter(g, -1, k, anchor=(ax_, ay))
        v = cv2.boxFilter(g * g, -1, k, anchor=(ax_, ay)) - gm * gm
        hit = v < best
        best, val = np.where(hit, v, best), np.where(hit[..., None], m, val)
    return val


def paint(p):
    im = cv2.imread(str(p), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    a = im[..., 3:]
    rgb = im[..., :3] * a
    # pędzel: plamy w układzie postaci zostają z ilustracji, tu tylko scalenie światła i dopisków
    flat = (np.clip(rgb / np.maximum(a, 0.02), 0, 1) * 255).astype(np.uint8)
    flat = kuwahara(flat, 3)
    out = np.dstack([flat.astype(np.float32) / 255 * a, a])
    h, w = out.shape[:2]
    return cv2.resize(out, (round(w * SCALE), round(h * SCALE)), interpolation=cv2.INTER_AREA)


def save(p, pm):
    a = pm[..., 3:]
    rgb = np.where(a > 0.004, pm[..., :3] / np.maximum(a, 0.004), 0)
    p.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(p), (np.clip(np.dstack([rgb, a]), 0, 1) * 255 + 0.5).astype(np.uint8))


ax, gy = round(meta["anchor_x"] * SCALE), round(meta["ground"] * SCALE)
info = {}
for st, n in meta["frames"].items():
    fr = [paint(RAW / f"{st}_{i:02d}.png") for i in range(n)]
    al = np.max([f[..., 3] for f in fr], 0) > 0.02
    xs, ys = np.where(al.any(0))[0], np.where(al.any(1))[0]
    half = max(ax - xs[0], xs[-1] - ax) + PAD
    y0, y1 = max(0, ys[0] - PAD), max(gy, ys[-1]) + 4
    big = np.zeros((y1 - y0, half * 2 * n, 4), np.float32)
    for i, f in enumerate(fr):
        f = cv2.copyMakeBorder(f, 0, max(0, y1 - f.shape[0]), half, half, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0))
        big[:, i * half * 2:(i + 1) * half * 2] = f[y0:y1, ax:ax + half * 2]
    save(REPO / f"assets/anim/boss/{ART}/{ART}_{st}.png", big)
    info[st] = {"size": [int(half * 2), int(y1 - y0)], "frames": n, "anchor": [int(half), int(gy - y0)]}
    if st == "idle":
        a0 = fr[0][..., 3] > 0.3
        x, y = np.where(a0.any(0))[0], np.where(a0.any(1))[0]
        info["figure_h"] = int(gy - y[0])
        half0 = max(ax - x[0], x[-1] - ax) + 2
        cut = fr[0][y[0]:gy + 1, ax - half0:ax + half0]
        k = STATIC_H / cut.shape[0]
        small = cv2.resize(cut, (round(cut.shape[1] * k), STATIC_H), interpolation=cv2.INTER_AREA)
        save(REPO / f"assets/sprites/v3/cellar/{ART}.png", small)
        info["static"] = [small.shape[1], STATIC_H]
info["loop_px"] = round(meta["loop"] * SCALE, 1)

# SpriteFrames i wpisy manifestu
SPEC = {  # fps, pętla, tiki, hit_frame, gore, opis
    "idle": (6, True, None, None, "none", "stanie: ciężki oddech, iglice i obręcz dociągają"),
    "walk": (0, True, None, None, "none", "marsz: powłóczy płaszczem, na jedną nogę wali się mocniej; stopa w podporze cofa się równo z marszem"),
    "attack": (10, True, [1, 1, 1, 2, 1, 2, 2, 1, 1], 5, "none", "cios: cofnięcie i ręka za płaszcz, wypad pazurami w przód; hit_frame = uderzenie"),
    "hit": (12, False, None, 0, "blood", "trafienie: odrzut, krew, iglice drgają"),
    "die": (10, False, [1, 1, 1, 1, 2, 1, 1, 1, 2, 2], 4, "blood", "śmierć: runięcie (hit_frame = o posadzkę), rozpad w popiół i żar"),
}
STEP_PX_S, ZOOM = 35, 2.5
info["fig"] = STATIC_H * ZOOM / info["figure_h"]
ext, sub, anims, rows, k = [], [], [], [], 0
for j, (st, (fps, loop, dur, hit, gore, note)) in enumerate(SPEC.items(), 1):
    d = info[st]
    n, (w, h) = d["frames"], d["size"]
    dur = dur or [1] * n
    if st == "walk":
        fps = round(n * STEP_PX_S / (info["loop_px"] * info["fig"]), 2)
    f = f"assets/anim/boss/{ART}/{ART}_{st}.png"
    ext.append(f'[ext_resource type="Texture2D" path="res://{f}" id="{j}"]')
    fr = []
    for i in range(n):
        k += 1
        sub.append(f'[sub_resource type="AtlasTexture" id="A{k}"]\natlas = ExtResource("{j}")\nregion = Rect2({i * w}, 0, {w}, {h})\nfilter_clip = true\n')
        fr.append(f'{{"duration": {float(dur[i])}, "texture": SubResource("A{k}")}}')
    anims.append(f'{{"frames": [{", ".join(fr)}], "loop": {str(loop).lower()}, "name": &"{ART}_{st}", "speed": {float(fps)}}}')
    e = {"id": f"{ART}_{st}", "file": f, "category": "Animacje", "size": [w, h], "scale": 1, "display_scale": round(info["fig"], 4),
         "filter": "linear", "frames": n, "fps": fps, "loop": loop, "durations": dur, "hit_frame": hit, "gore": gore,
         "spriteframes": f"assets/anim/boss/{ART}/{ART}.tres", "animations": [f"{ART}_{st}"], "anchor": d["anchor"], "figure_h": info["figure_h"]}
    if st == "walk":
        e |= {"loop_px": info["loop_px"], "walk_px_s": STEP_PX_S}
    rows.append(e | {"status": "placeholder", "source": "three.js: art/v3/three/bossy/boss_8/ z ilustracji 8 autora (28.12.2026 – ROBOCZE)", "note": note})
rows.insert(0, {"id": ART, "file": f"assets/sprites/v3/cellar/{ART}.png", "size": info["static"], "scale": 1, "display_scale": 1, "frames": 1,
                "category": "Postacie", "status": "placeholder", "filter": "linear", "source": rows[0]["source"],
                "note": "Boss losowy 8 na polu (BossFigure); taśmy _idle, _walk, _attack, _hit, _die."})
(REPO / f"assets/anim/boss/{ART}/{ART}.tres").write_text(
    f'[gd_resource type="SpriteFrames" load_steps={k + len(ext) + 1} format=3]\n\n' + "\n".join(ext) + "\n\n" + "\n".join(sub)
    + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")
print("\n".join("    " + json.dumps(e, ensure_ascii=False) + "," for e in rows))
