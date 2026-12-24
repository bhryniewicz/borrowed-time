"""Pokaz wygranej bębna: numery barw z render.mjs → taśmy gry.
python3 pack.py DIR [--arkusz=plik.png [--co=3]] | [--manifest] ; potem godot --headless --import.
Wyjście: assets/anim/reels_drum_prize/<nagroda>.png (klatka 220×160 komórek, tokeny, alfa 0/255) + .tres,
wpisy `reel_drum_prize_<nagroda>` w data/assets.json (tylko one się zmieniają)."""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/anim/reels_drum_prize"
W, H, FPS, COLS, PX = 220, 160, 30, 8, 6
NAMES = ["void", "void-deep", "wall-seam", "panel", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone", "alarm",
         "blood", "scab", "scab-dark", "grace", "grace-dark", "iron-shadow"]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
HOLE = len(NAMES)  # komórka pusta
LUT = np.zeros((HOLE + 1, 4), np.uint8)
for i, n in enumerate(NAMES):
    LUT[i] = [int(TOK[n][k:k + 2], 16) for k in (1, 3, 5)] + [255]
WHAT = {"big_blood": "imadło dokręca się, serce pęka i chlusta krwią", "big_souls": "teczka otwiera się, zielone wyciągi",
        "big_sand": "zegarek na łańcuchu: wahadło, wskazówki wstecz, błysk koperty",
        "schematic": "nóż przybija zwój, arkusz się rozwija (rysunek Maszyny dokłada gra)",
        "jackpot": "Szef wyjeżdża, oczy zapalają się, wybuch i deszcz krwi"}
GORE = {"big_blood": "full", "jackpot": "full", "schematic": "full"}


def load(d, k):
    info = json.loads((d / f"{k}.json").read_text())
    return info, np.minimum(np.fromfile(d / f"{k}.idx", np.uint8), HOLE).reshape(-1, H, W)


def tres(k, n, png):
    s = [f'[gd_resource type="SpriteFrames" load_steps={n + 2} format=3]\n',
         f'[ext_resource type="Texture2D" path="res://{png}" id="1"]\n']
    for i in range(n):
        s.append(f'[sub_resource type="AtlasTexture" id="A{i}"]\natlas = ExtResource("1")\n'
                 f"region = Rect2({i % COLS * W}, {i // COLS * H}, {W}, {H})\nfilter_clip = true\n")
    fr = ", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("A{i}")\n}}' for i in range(n))
    s.append(f'[resource]\nanimations = [{{\n"frames": [{fr}],\n"loop": false,\n"name": &"{k}",\n"speed": {FPS}.0\n}}]\n')
    (OUT / f"{k}.tres").write_text("\n".join(s))


def manifest(rows):
    p = ROOT / "data/assets.json"
    s = p.read_text()
    for e in rows:
        body = "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
        at = re.search(r'    \{\n      "id": "%s".*?\n    \}' % e["id"], s, re.S)
        if at:
            s = s[:at.start()] + body + s[at.end():]
        else:
            a = re.search(r'    \{\n      "id": "reel_sym_big_blood"', s).start()
            s = s[:a] + body + ",\n" + s[a:]
    json.loads(s)
    p.write_text(s)


def main():
    raw = Path(sys.argv[1])
    opt = dict((a[2:].split("=", 1) + [""])[:2] for a in sys.argv[2:])
    keys = [k for k in WHAT if (raw / f"{k}.idx").exists()]
    if "arkusz" in opt:
        rows = []
        for k in keys:
            a = LUT[load(raw, k)[1]][::int(opt.get("co") or 3)]
            a = np.concatenate([a, np.zeros((-len(a) % 6, H, W, 4), np.uint8)])
            rows += [np.concatenate(list(a[i:i + 6]), 1) for i in range(0, len(a), 6)]
        im = Image.fromarray(np.concatenate(rows, 0))
        bg = Image.new("RGBA", im.size, (36, 35, 42, 255))
        bg.alpha_composite(im)
        bg.convert("RGB").save(opt["arkusz"])
        return
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for k in keys:
        info, a = load(raw, k)
        n, T = len(a), info["T"]
        sheet = np.full((H * -(-n // COLS), W * COLS), HOLE, np.uint8)
        for i, f in enumerate(a):
            sheet[i // COLS * H:(i // COLS + 1) * H, i % COLS * W:(i % COLS + 1) * W] = f
        png = f"assets/anim/reels_drum_prize/{k}.png"
        im = Image.fromarray(sheet, "P")
        im.putpalette(LUT[:, :3].tobytes())
        im.save(ROOT / png, optimize=True, transparency=HOLE)
        assert (np.asarray(Image.open(ROOT / png).convert("RGBA"))[sheet < HOLE] == LUT[sheet[sheet < HOLE]]).all()
        tres(k, n, png)
        ev = {e: round(v * FPS) for e, v in T.items() if e != "end"}
        still = {"jackpot": ev["hit"] + 15, "schematic": ev.get("hold", 0), "big_souls": 0}.get(k, 0)
        rows.append({"id": f"reel_drum_prize_{k}", "file": png, "category": "Animacje", "size": [W, H],
                     "anchor": [W // 2, H // 2], "scale": PX, "frames": n, "fps": FPS, "loop": False,
                     "hit_frame": ev["hit"], "gore": GORE.get(k, "none"), "events": {**ev, "still": still},
                     "spriteframes": f"assets/anim/reels_drum_prize/{k}.tres", "animations": [k],
                     "layer": "prize_icon", "status": "placeholder", "source": "three.js: art/v3/three/drum_prize/",
                     "note": f"pokaz wygranej wielkiego bębna: {WHAT[k]}. Komórka {PX} px, Nearest, tylko tokeny"})
        print(png, sheet.shape[1::-1], n, "kl.", f"{(ROOT / png).stat().st_size / 1024:.0f} KB,",
              f"VRAM {sheet.size * 4 / 1e6:.1f} MB", ev)
    if "manifest" in opt:
        manifest(rows)


main()
