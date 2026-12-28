#!/usr/bin/env python3
"""Klatki → taśmy gry bossa the_clog: python3 pack.py OUT_DIR WPISY.json
  assets/anim/boss/the_clog/boss_fig_the_clog_<stan>.png + the_clog.tres, sprite statyczny w assets/sprites/v3/cellar/; wpisy manifestu do WPISY.json.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
ART, W, H, FX, FY = "boss_fig_the_clog", 552, 400, 242, 384
DIR, STILL_H = "assets/anim/boss/the_clog", 101  # wysokość jak boss_main (BossFigure.ZOOM × 101 px)
STILL = f"assets/sprites/v3/cellar/{ART}.png"
WALK_PX_S, STRIDE = 35, 2.7 * 36 * 0.98  # marsz bossa na ekranie; droga na pętlę w px taśmy
S = {  # fps, pętla, hit_frame, czasy, krew, opis
    "idle": (6, True, None, [1] * 8, "none", "stanie, pętla: masa oddycha, koło w brzuchu obraca się o jedną szprychę"),
    "walk": (0, True, None, [1] * 16, "none", "marsz, pętla: prawa ręka wbija pazury w posadzkę i wciąga masę, koło toczy się w rytm; "
             "dłoń w podporze cofa się równo z marszem; zwrot w prawo"),
    "attack": (10, False, 7, [1, 1, 1, 1, 2, 1, 1, 2, 1, 1], "none", "cios: masa odchyla się, ręka w górę, koło rozpędza się i jaśnieje, klatka 7 = uderzenie z wyładowaniem"),
    "hit": (12, False, 0, [1, 1, 1, 1], "blood", "trafienie, jednorazowo: odrzut, koło przygasa, krew"),
    "die": (10, False, 5, [1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2], "blood", "śmierć, jednorazowo: zwarcie w kole, masa topnieje w kałużę (hit_frame = opadnięcie), kałuża wsiąka w posadzkę"),
}
src, out = Path(sys.argv[1]), ROOT / DIR
out.mkdir(parents=True, exist_ok=True)
idle0 = Image.open(src / "idle_00.png").convert("RGBA")
a = np.asarray(idle0)[..., 3] > 110
ys, xs = np.where(a)
fig_h = FY - int(ys.min())
k = STILL_H / fig_h
half = max(FX - xs.min(), xs.max() - FX) + 2
pm = np.asarray(idle0.crop((FX - half, FY - fig_h, FX + half, FY))).astype(np.float32)
pm[..., :3] *= pm[..., 3:] / 255
size = (round(half * 2 * k), STILL_H)
ch = [np.asarray(Image.fromarray(pm[..., i]).resize(size, Image.LANCZOS)) for i in range(4)]
al = np.clip(ch[3], 0, 255)
rgb = [np.clip(c / np.maximum(al, 1) * 255, 0, 255) for c in ch[:3]]
Image.fromarray(np.dstack([*rgb, al]).astype(np.uint8)).save(ROOT / STILL)
SRC = "art/v3/three/bossy/boss_6 (podmalówka three.js + paint.py) z ilustracji autora boss_6 (28.12.2026)"
entries = [{"id": ART, "file": STILL, "size": list(size), "scale": 1, "display_scale": 2.5, "frames": 1, "category": "Postacie",
            "status": "placeholder", "source": SRC, "note": "Boss losowy 6 (the_clog): sprite statyczny, w grze zastępują go taśmy.", "filter": "linear"}]
ext, sub, anims, n = [], [], [], 0
for e, (st, (fps, loop, hit, dur, gore, note)) in enumerate(S.items(), 1):
    fs = sorted(src.glob(f"{st}_??.png"))
    assert len(fs) == len(dur), (st, len(fs))
    sheet = Image.new("RGBA", (W * len(fs), H))
    for i, f in enumerate(fs):
        sheet.paste(Image.open(f).convert("RGBA"), (i * W, 0))
    file = f"{DIR}/{ART}_{st}.png"
    sheet.save(ROOT / file, optimize=True)
    zoom = 2.5 * STILL_H / fig_h
    if st == "walk":
        fps = round(len(fs) * WALK_PX_S / (STRIDE * zoom), 1)
    ext.append(f'[ext_resource type="Texture2D" path="res://{file}" id="{e}"]')
    fr = []
    for i, d in enumerate(dur):
        n += 1
        sub.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{n}"]\natlas = ExtResource("{e}")\nregion = Rect2({i * W}, 0, {W}, {H})\nfilter_clip = true\n')
        fr.append('{\n"duration": %.1f,\n"texture": SubResource("AtlasTexture_%d")\n}' % (d, n))
    anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %.1f\n}' % (", ".join(fr), str(loop).lower(), ART, st, fps))
    en = {"id": f"{ART}_{st}", "file": file, "category": "Animacje", "size": [W, H], "scale": 1, "display_scale": 1.0, "filter": "linear", "frames": len(fs),
          "fps": fps, "loop": loop, "durations": dur, "hit_frame": hit, "gore": gore, "spriteframes": f"{DIR}/the_clog.tres", "animations": [f"{ART}_{st}"],
          "anchor": [FX, FY], "figure_h": fig_h}
    if st == "walk":
        en |= {"loop_px": round(STRIDE, 1), "walk_px_s": WALK_PX_S}
    entries.append(en | {"status": "placeholder", "source": SRC, "note": note})
(out / "the_clog.tres").write_text(f"[gd_resource type=\"SpriteFrames\" load_steps={n + len(ext) + 1} format=3]\n\n" + "\n".join(ext) + "\n\n" + "\n".join(sub)
                                   + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")
Path(sys.argv[2]).write_text(",\n".join(json.dumps(x, ensure_ascii=False) for x in entries))
print("figure_h", fig_h, "still", size)
