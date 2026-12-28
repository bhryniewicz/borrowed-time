#!/usr/bin/env python3
"""Klatki alchemika → taśmy, SpriteFrames, sprite statyczny i blok manifestu: python3 pack.py <klatki> <render/meta.json>
Kadr wspólny dla taśmy, `anchor` = stopy na posadzce, `figure_h` = wzrost w staniu. Blok wpisów idzie na stdout
(do data/assets.json wstawia go człowiek albo agent małą edycją)."""
import json
import sys
from pathlib import Path

import cv2
import numpy as np

ID, STILL_H = "boss_fig_distiller", 116
ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/anim/boss" / ID
SCALE, WALK = 41.0, 35  # px taśmy na jednostkę, tempo marszu na ekranie (px/s)
ZOOM = 2.5  # BossFigure.ZOOM
SRC = "three.js: art/v3/three/bossy/boss_5/ z ilustracji 5 autora (28.12.2026 – ROBOCZE)"
ST = {  # klatki, fps, pętla, tiki, hit_frame, gore, opis
    "idle": (8, 6, True, None, None, "none", "stanie: ciężki oddech, szpony pracują, płyn w kolbie faluje i świeci"),
    "walk": (16, 0, True, None, None, "none", "marsz w prawo: kołysze się pod ciężarem kolby, płyn spóźnia się za krokiem, płaszcz wlecze "
             "się z tyłu; stopa w podporze cofa się równo z marszem (`loop_px` px taśmy na pętlę)"),
    "attack": (9, 10, True, [1, 1, 2, 2, 1, 2, 1, 1, 1], 4, "none", "cios: cofnięcie, dłoń w górze, kolba jaśnieje, potem wypad i łuk dłoni "
               "z oparem w przód; hit_frame = uderzenie"),
    "hit": (4, 12, False, None, 0, "blood", "trafienie: odrzut, dłonie do kolby, płyn chlusta w kolbie, krew"),
    "die": (12, 10, False, [1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1], 4, "blood", "śmierć: łapie pękającą kolbę, szkło strzela (hit_frame) i płyn "
            "się wylewa, płaszcz siada w stertę, reszta rozchodzi się w popiół"),
}


def box(a):
    y, x = np.where(a > 8)
    return x.min(), y.min(), x.max() + 1, y.max() + 1


def lift(im):
    """Jaśniej na ciemną posadzkę: ciało trochę, zielone szkło i opar mocniej."""
    f = im.astype(np.float32)
    green = np.clip((f[:, :, 1] - np.maximum(f[:, :, 0], f[:, :, 2])) / 14, 0, 1)
    f[:, :, :3] *= (1.13 + 0.22 * cv2.GaussianBlur(green, (0, 0), 2))[..., None]
    return np.clip(f, 0, 255).round().astype(np.uint8)


def main():
    src, meta = Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text())
    OUT.mkdir(parents=True, exist_ok=True)
    fr = {s: [lift(cv2.imread(str(src / f"{s}_{i}.png"), cv2.IMREAD_UNCHANGED)) for i in range(v[0])] for s, v in ST.items()}
    b = box(fr["idle"][0][:, :, 3])
    fh = b[3] - b[1]
    still = fr["idle"][0][b[1]:b[3], b[0]:b[2]].astype(np.float32)
    still[:, :, :3] *= still[:, :, 3:] / 255
    still = cv2.resize(still, (round((b[2] - b[0]) * STILL_H / fh), STILL_H), interpolation=cv2.INTER_AREA)
    still[:, :, :3] /= np.maximum(still[:, :, 3:] / 255, 1 / 255)
    f = ROOT / "assets/sprites/v3/cellar" / f"{ID}.png"
    cv2.imwrite(str(f), np.clip(still, 0, 255).round().astype(np.uint8))
    ents = [{"id": ID, "file": str(f.relative_to(ROOT)), "size": [still.shape[1], STILL_H], "scale": 1, "display_scale": 1, "frames": 1,
             "category": "Postacie", "status": "placeholder", "filter": "linear", "source": SRC,
             "note": "Boss losowy 5 na polu (BossFigure): alchemik z kolbą w brzuchu; taśmy _idle, _walk, _attack, _hit, _die."}]
    k = STILL_H * ZOOM / fh
    loop_px = meta["loop_units"] * SCALE
    ext, sub, anims = [], [], []
    for n, (s, (cnt, fps, loop, dur, hit, gore, note)) in enumerate(ST.items(), 1):
        fps = fps or round(cnt * WALK / (loop_px * k), 2)
        dur = dur or [1] * cnt
        vw, vh, cx, cy = meta[f"{s}0"]["view"]
        h, w = fr[s][0].shape[:2]
        ax, ay = round((vw / 2 - cx) * SCALE), round(h + cy * SCALE)
        bs = [box(f[:, :, 3]) for f in fr[s]]
        cut = [(i, q) for i, q in enumerate(bs) if q[0] <= 1 or q[2] >= w - 1 or q[1] <= 1]
        if cut:
            print("UCIĘTE", s, cut, file=sys.stderr)
        half = int(min(ax, w - ax, max(ax - min(q[0] for q in bs), max(q[2] for q in bs) - ax) + 12))
        top, bot = int(max(0, min(q[1] for q in bs) - 12)), int(min(h, max(max(q[3] for q in bs), ay) + 6))
        strip = np.concatenate([f[top:bot, ax - half:ax + half] for f in fr[s]], 1)
        name = f"{ID}_{s}"
        cv2.imwrite(str(OUT / f"{name}.png"), strip)
        W, H = half * 2, bot - top
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/anim/boss/{ID}/{name}.png" id="{n}"]')
        fs = []
        for i in range(cnt):
            sub.append(f'[sub_resource type="AtlasTexture" id="{s}_{i}"]\natlas = ExtResource("{n}")\n'
                       f"region = Rect2({i * W}, 0, {W}, {H})\nfilter_clip = true\n")
            fs.append(f'{{\n"duration": {float(dur[i])},\n"texture": SubResource("{s}_{i}")\n}}')
        anims.append(f'{{\n"frames": [{", ".join(fs)}],\n"loop": {str(loop).lower()},\n"name": &"{name}",\n"speed": {float(fps)}\n}}')
        e = {"id": name, "file": f"assets/anim/boss/{ID}/{name}.png", "category": "Animacje", "size": [W, H], "scale": 1,
             "display_scale": round(k, 4), "filter": "linear", "frames": cnt, "fps": fps, "loop": loop, "durations": dur,
             "hit_frame": hit, "gore": gore, "spriteframes": f"assets/anim/boss/{ID}/{ID}.tres", "animations": [name],
             "anchor": [half, ay - top], "figure_h": int(fh)}
        if s == "walk":
            e |= {"loop_px": round(loop_px, 1), "walk_px_s": WALK}
        ents.append(e | {"status": "placeholder", "source": SRC, "note": note})
    (OUT / f"{ID}.tres").write_text(f'[gd_resource type="SpriteFrames" load_steps={len(ext) + len(sub) + 1} format=3]\n\n' + "\n".join(ext)
                                    + "\n\n" + "\n".join(sub) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")
    print(",\n".join(json.dumps(e, ensure_ascii=False, indent=2) for e in ents))


if __name__ == "__main__":
    main()
