#!/usr/bin/env python3
"""Taśmy bossa 4 z pomalowanych klatek: python3 pack.py <katalog z paint.py> [plik na wpisy manifestu]

Zapis: assets/anim/boss/<ID>/ (PNG + <ID>.tres), sprite assets/sprites/v3/cellar/<ID>.png. Wpisy do data/assets.json
wypisuje do pliku – wkleja się je ręcznie (manifest jest wspólny). Potem godot --headless --import.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[5]
ID = "boss_fig_bell_bailiff"
FOOT = (240, 462)
K = 0.8               # skala taśmy względem klatki z paint.py
STILL_H = 136         # wysokość sprite'a; BossFigure.ZOOM 2,5 → 340 px ekranu
LOOP, PX_S = 74.02, 35  # droga na pętlę (px klatki, z scene.js), marsz (px ekranu/s)
SRC = "three.js: art/v3/three/bossy/boss_4/ z ilustracji 4 autora (28.12.2026 – ROBOCZE)"
SETS = {
    "idle": dict(fps=6, loop=True, dur=[1] * 8, hit=None, gore="none",
        note="stanie: ciężki oddech, dzwony ledwo się kołyszą, szpony drgają"),
    "walk": dict(fps=0, loop=True, dur=[1] * 16, hit=None, gore="none",
        note="marsz: wali się z nogi na nogę, osiada po każdym kroku, dzwony i sztandar spóźniają się za barkami; "
             "stopa w podporze cofa się równo z marszem"),
    "attack": dict(fps=10, loop=True, dur=[1, 1, 1, 2, 1, 1, 2, 1, 1, 1], hit=5, gore="none",
        note="cios: szpony w górę i do tyłu, oczy jaśnieją, zamach w dół przed siebie, dzwony szarpie w bok; hit_frame = uderzenie"),
    "hit": dict(fps=12, loop=False, dur=[1] * 4, hit=0, gore="blood", note="trafienie: odrzut, krew, dzwony odskakują"),
    "die": dict(fps=10, loop=False, dur=[1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 2], hit=5, gore="blood",
        note="śmierć: pada na kolana (hit_frame = o posadzkę), oczy gasną, sztandar go przykrywa, rozpad w popiół"),
}


def load(d, a, i):
    im = cv2.imread(str(d / f"{a}_{i:02d}.png"), -1).astype(np.float32)
    im[..., :3] *= im[..., 3:] / 255.0
    return im


def save(path, im):
    a = im[..., 3:]
    rgb = np.where(a > 1, im[..., :3] * 255.0 / np.maximum(a, 1), 0)
    cv2.imwrite(str(path), np.clip(np.dstack([rgb, a]) + 0.5, 0, 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])


def box(im, t=60):
    y, x = np.where(im[..., 3] > t)
    return x.min(), y.min(), x.max() + 1, y.max() + 1


def main():
    d = Path(sys.argv[1])
    out = ROOT / "assets/anim/boss" / ID
    out.mkdir(parents=True, exist_ok=True)
    small = lambda im, k: cv2.resize(im, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
    rest = load(d, "idle", 0)
    b = box(rest)
    fig_h = (b[3] - b[1]) * K
    ks = STILL_H / (b[3] - b[1])
    half = int(max(FOOT[0] - b[0], b[2] - FOOT[0])) + 4      # kadr symetryczny: stopy w środku
    st = small(rest[b[1]:b[3], FOOT[0] - half:FOOT[0] + half], ks)
    save(ROOT / f"assets/sprites/v3/cellar/{ID}.png", st)
    screen = 2.5 * STILL_H / fig_h
    entries = [{"id": ID, "file": f"assets/sprites/v3/cellar/{ID}.png", "size": [st.shape[1], st.shape[0]], "scale": 1,
        "display_scale": 1, "frames": 1, "category": "Postacie", "status": "placeholder", "filter": "linear", "source": SRC,
        "note": "Boss losowy 4 na polu (BossFigure): rogaty z trzema dzwonami i sztandarem; taśmy _idle, _walk, _attack, _hit, _die."}]
    ext, sub, anims, n = [], [], [], 0
    for e, (a, s) in enumerate(SETS.items(), 1):
        fr = [load(d, a, i) for i in range(len(s["dur"]))]
        al = np.max([f[..., 3] for f in fr], 0)
        y, x = np.where(al > 3)
        x0, y0, x1, y1 = max(0, x.min() - 6), max(0, y.min() - 12), min(480, x.max() + 7), min(500, y.max() + 7)
        x0, y0 = x0 // 5 * 5, y0 // 5 * 5                    # ×0,8 → całe piksele
        x1, y1 = -(-x1 // 5) * 5, -(-y1 // 5) * 5
        fr = [small(f[y0:y1, x0:x1], K) for f in fr]
        h, w = fr[0].shape[:2]
        save(out / f"{ID}_{a}.png", np.hstack(fr))
        fps = s["fps"] or round(len(fr) * PX_S / (LOOP * K * screen), 1)
        ent = {"id": f"{ID}_{a}", "file": f"assets/anim/boss/{ID}/{ID}_{a}.png", "category": "Animacje", "size": [w, h],
            "scale": 1, "display_scale": round(screen, 4), "filter": "linear", "frames": len(fr), "fps": fps, "loop": s["loop"],
            "durations": s["dur"], "hit_frame": s["hit"], "gore": s["gore"], "spriteframes": f"assets/anim/boss/{ID}/{ID}.tres",
            "animations": [f"{ID}_{a}"], "anchor": [round((FOOT[0] - x0) * K), round((b[3] - y0) * K)], "figure_h": round(fig_h)}
        if a == "walk":
            ent |= {"loop_px": round(LOOP * K, 1), "walk_px_s": PX_S}
        entries.append(ent | {"status": "placeholder", "source": SRC, "note": s["note"]})
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/anim/boss/{ID}/{ID}_{a}.png" id="{e}"]')
        rows = []
        for i, t in enumerate(s["dur"]):
            n += 1
            sub.append(f'[sub_resource type="AtlasTexture" id="A{n}"]\natlas = ExtResource("{e}")\n'
                       f'region = Rect2({i * w}, 0, {w}, {h})\nfilter_clip = true\n')
            rows.append(f'{{\n"duration": {float(t)},\n"texture": SubResource("A{n}")\n}}')
        anims.append(f'{{\n"frames": [{", ".join(rows)}],\n"loop": {str(s["loop"]).lower()},\n"name": &"{ID}_{a}",\n"speed": {float(fps)}\n}}')
        print(a, len(fr), "kl.", (w, h), "fps", fps, "hit", s["hit"], "taśma", w * len(fr))
    (out / f"{ID}.tres").write_text(f'[gd_resource type="SpriteFrames" load_steps={len(ext) + len(sub) + 1} format=3]\n\n'
        + "\n".join(ext) + "\n\n" + "\n".join(sub) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")
    if len(sys.argv) > 2:
        Path(sys.argv[2]).write_text("".join("    " + json.dumps(e, ensure_ascii=False) + ",\n" for e in entries))


main()
