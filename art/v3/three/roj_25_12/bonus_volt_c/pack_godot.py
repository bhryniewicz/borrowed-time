#!/usr/bin/env python3
"""bonus_volt_c -> gra: tasmy przemiany ukladane w siatke 8x2 (pasek ma 8304 px, czesc kart graficznych bierze
najwyzej 8192) i SpriteFrames w assets/anim/bonus_volt/. `glass`: szklo banki w luku bylo plaska, jasna tarcza
(odstawalo od ciemnego panelu) – przyciemnione od srodka ku brzegom, luk zostaje jasny. Wpisy bonus_volt_* sa w data/assets.json."""
import os
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../../.."))
SRC = "assets/sprites/v3/roj/"
OUT = "assets/anim/bonus_volt/"


GLASS = (259, 117, 46)  # srodek i promien szkla (px panelu)


def glass(im, ox=0, oy=0):
    """Przyciemnia blekit szkla; (ox, oy) – polozenie obrazka w panelu."""
    a = np.asarray(im.convert("RGB")).astype(float)
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    d = np.hypot(xx + ox - GLASS[0], yy + oy - GLASS[1]) / GLASS[2]
    blue = np.clip((a[..., 2] - a[..., 0] - 30) / 40, 0, 1) * np.clip((190 - a[..., 0]) / 60, 0, 1) * (d < 1.05)
    k = 0.92 - 0.62 * np.clip(d, 0, 1) ** 1.3
    a *= (1 - blue * (1 - k))[..., None]
    return Image.fromarray(a.round().astype("uint8"))


def grid(name, w, h, cols):
    im = Image.open(os.path.join(ROOT, SRC, name + ".png"))
    im = im.convert("RGBA" if im.mode == "P" else im.mode)
    n = im.width // w
    g = Image.new(im.mode, (cols * w, -(-n // cols) * h))
    for i in range(n):
        fr = im.crop((i * w, 0, (i + 1) * w, h))
        g.paste(glass(fr) if im.mode == "RGB" else fr, (i % cols * w, i // cols * h))
    if im.mode == "RGBA":  # duze przezroczyste pole – 8 bit palety jak w pasku
        g = g.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    g.save(os.path.join(ROOT, OUT, name + "_grid.png"), optimize=True)


def tres(out, tapes):
    subs, anims, ext = [], [], []
    for t, (anim, path, w, h, n, cols, fps, loop) in enumerate(tapes, 1):
        ext.append(f'[ext_resource type="Texture2D" path="res://{path}" id="{t}"]')
        fr = []
        for i in range(n):
            k = len(subs) + 1
            subs.append(f'[sub_resource type="AtlasTexture" id="A{k}"]\natlas = ExtResource("{t}")\n'
                        f'region = Rect2({i % cols * w}, {i // cols * h}, {w}, {h})\nfilter_clip = true\n')
            fr.append(f'{{\n"duration": 1.0,\n"texture": SubResource("A{k}")\n}}')
        anims.append('{\n"frames": [' + ", ".join(fr) + f'],\n"loop": {str(loop).lower()},\n"name": &"{anim}",\n'
                     f'"speed": {float(fps)}\n}}')
    head = f'[gd_resource type="SpriteFrames" load_steps={len(subs) + len(ext) + 1} format=3]\n'
    body = "\n".join([head] + ext + [""] + subs + ["[resource]", "animations = [" + ", ".join(anims) + "]", ""])
    open(os.path.join(ROOT, OUT, out), "w").write(body)


os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)
grid("bonus_volt_c_morph", 519, 1080, 8)
grid("bonus_volt_c_morph_fx", 519, 1080, 8)
glass(Image.open(os.path.join(ROOT, SRC, "bonus_volt_c_frame.png"))).save(
    os.path.join(ROOT, OUT, "bonus_volt_c_top.png"), optimize=True)
idle = Image.open(os.path.join(ROOT, SRC, "bonus_volt_c_idle.png")).convert("RGB")
for f in range(8):
    idle.paste(glass(idle.crop((f * 134, 0, f * 134 + 134, 136)), 192, 54), (f * 134, 0))
idle.save(os.path.join(ROOT, OUT, "bonus_volt_c_idle_glass.png"), optimize=True)
tres("bonus_volt_morph.tres", [
    ("morph", OUT + "bonus_volt_c_morph_grid.png", 519, 1080, 16, 8, 14, False),
    ("morph_fx", OUT + "bonus_volt_c_morph_fx_grid.png", 519, 1080, 16, 8, 14, False)])
tres("bonus_volt_idle.tres", [
    ("idle", OUT + "bonus_volt_c_idle_glass.png", 134, 136, 8, 8, 10, True),
    ("jar", SRC + "bonus_volt_c_idle_jar.png", 40, 60, 8, 8, 10, True),
    ("knob_glow", SRC + "bonus_volt_c_knob_glow.png", 108, 108, 8, 8, 12, True)])
