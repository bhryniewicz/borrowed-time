#!/usr/bin/env python3
"""Taśmy błysku z surowego światła three.js: python3 pack.py DIR [--podglad=plik.png] ; potem godot --headless --import.

Światło (256×256) uśrednia się do komórki ikony (64×64), dostaje 5 stopni i podnosi barwę komórki: najpierw do barwy
kamienia (MID), potem do światła (TOP). Ikona, tusz i alfa zostają nietknięte; pierwsza i ostatnia klatka = ikona
piksel w piksel. Zapisuje assets/anim/crystal/crystal_flash_<id>.png i crystal_flash.tres."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/anim/crystal"
FRAMES, FPS, N, LEVELS = 16, 20, 64, 5
STONES = ["quartz", "garnet", "onyx", "opal", "amethyst"]
MID = {"quartz": "f2dcdc", "garnet": "ee1c1c", "onyx": "75738a", "opal": "f2dcdc", "amethyst": "a25ee0"}
TOP = {"quartz": "ffffff", "garnet": "ffe9e4", "onyx": "f7f4ff", "opal": "ffffff", "amethyst": "f6e8ff"}
ROCK = {"amethyst": 0.45}
INK = (0x1B, 0x1A, 0x1D)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def light(p):
    a = np.asarray(Image.open(p).convert("L"), float) / 255.0
    k = a.shape[0] // N
    return a.reshape(N, k, N, k).mean((1, 3))


def build(raw, cid, icon):
    a = np.asarray(Image.open(icon).convert("RGBA"))
    cell = a[::2, ::2].astype(float)
    ink = (cell[..., :3] == INK).all(-1) | (cell[..., 3] < 128)
    out = []
    for f in range(FRAMES):
        if f in (0, FRAMES - 1):
            out.append(a.copy())
            continue
        v = np.clip(light(raw / f"{cid}_{f:02d}.png"), 0, 1)
        if cid in ROCK:  # skała i oprawa odbijają słabiej niż kamień
            v = v * np.where(np.ptp(cell[..., :3], axis=-1) < 48, ROCK[cid], 1.0)
        v = np.round(v * LEVELS) / LEVELS
        v[ink] = 0.0  # kreska tuszu i obrys zostają – błysk nigdy nie wychodzi poza kamień
        lo, hi = np.clip(v * 2, 0, 1)[..., None], np.clip(v * 2 - 1, 0, 1)[..., None]
        c = cell[..., :3]
        c = np.maximum(c, c + (rgb(MID[cid]) - c) * lo * 0.8)
        c = c + (rgb(TOP[cid]) - c) * hi
        big = np.kron(np.round(c).astype(np.uint8), np.ones((2, 2, 1), np.uint8))
        fr = a.copy()
        lit = np.kron(v > 0, np.ones((2, 2), bool))
        fr[lit, :3] = big[lit]
        out.append(fr)
    return out


def tres():
    n = len(STONES)
    s = [f"[gd_resource type=\"SpriteFrames\" load_steps={n * FRAMES + n + 1} format=3]\n"]
    s += [f'[ext_resource type="Texture2D" path="res://assets/anim/crystal/crystal_flash_{c}.png" id="{i + 1}"]'
          for i, c in enumerate(STONES)]
    s.append("")
    for i in range(n):
        for f in range(FRAMES):
            s.append(f'[sub_resource type="AtlasTexture" id="A{i}_{f}"]\natlas = ExtResource("{i + 1}")\n'
                     f"region = Rect2({f * N * 2}, 0, {N * 2}, {N * 2})\nfilter_clip = true\n")
    anims = []
    for i, c in enumerate(STONES):
        fr = ", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("A{i}_{f}")\n}}' for f in range(FRAMES))
        anims.append(f'{{\n"frames": [{fr}],\n"loop": false,\n"name": &"flash_{c}",\n"speed": {FPS}.0\n}}')
    s.append("[resource]\nanimations = [" + ", ".join(anims) + "]\n")
    (OUT / "crystal_flash.tres").write_text("\n".join(s))


def main():
    raw = Path(sys.argv[1])
    ids = {a["id"]: a["file"] for a in json.load(open(ROOT / "data/assets.json"))["assets"]}
    rows = []
    for c in STONES:
        fr = build(raw, c, ROOT / ids[f"icon_crystal_{c}"])
        rows.append(np.concatenate(fr, 1))
        Image.fromarray(rows[-1]).save(OUT / f"crystal_flash_{c}.png", optimize=True)
    tres()
    for a in sys.argv[2:]:
        if a.startswith("--podglad="):
            Image.fromarray(np.concatenate(rows, 0)).save(a.split("=", 1)[1])


main()
