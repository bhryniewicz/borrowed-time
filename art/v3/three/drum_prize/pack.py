"""Pokaz wygranej bębna: numery barw z render.mjs → taśmy gry.
python3 pack.py DIR [--arkusz=plik.png [--co=3]] | [--manifest] ; potem godot --headless --import.
Wyjście: assets/anim/reels_drum_prize/<nagroda>.png (płótno klatki 440×320 komórek, tokeny i półtony ikon, alfa 0/255) + .tres,
wpisy `reel_drum_prize_<nagroda>` w data/assets.json (tylko one się zmieniają)."""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/anim/reels_drum_prize"
W, H, FPS, PX = 440, 320, 30, 3
WIDE = 2048  # szerokość atlasu: klatki przycięte i ułożone półkami (AtlasTexture.margin odtwarza płótno)
NAMES = ["void", "void-deep", "wall-seam", "panel", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone", "alarm",
         "blood", "scab", "scab-dark", "grace", "grace-dark", "iron-shadow",
         "scab-deep", "gold-dark", "gold-dark+gold", "gold", "gold+bone", "grace-dark+grace", "panel+grace-dark", "grace+bone",
         "void-2", "steel-dark", "steel"]  # = TOK w kit.js; „a+b” = półton jak w ikonach
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
HOLE = len(NAMES)  # komórka pusta
LUT = np.zeros((HOLE + 1, 4), np.uint8)
for i, n in enumerate(NAMES):
    LUT[i] = [round(np.mean([int(TOK[q][k:k + 2], 16) for q in n.split("+")])) for k in (1, 3, 5)] + [255]
WHAT = {"big_coin": "moneta wyskakuje ze stosu, wiruje i wbija się w niego – fontanna monet", "big_blood": "imadło dokręca się, serce pęka i chlusta krwią", "big_souls": "teczka otwiera się, wylatują duszki",
        "big_sand": "złoty zegarek z otwartą kopertą na łańcuchu: wahadło, wskazówki wstecz, stop na dwunastej, wokół opada złoty pył",
        "schematic": "zwój uderza, arkusz się rozwija (rysunek Maszyny dokłada gra)",
        "survivor": "kapsuła się otwiera, demon spada z góry w zieloną ciecz, pokrywa się zatrzaskuje, kapsuła skacze i świeci",
        "jackpot": "Szef wyjeżdża, oczy zapalają się, wybuch i deszcz krwi"}
GORE = {"big_blood": "full", "jackpot": "full"}


def load(d, k):
    info = json.loads((d / f"{k}.json").read_text())
    return info, np.minimum(np.fromfile(d / f"{k}.idx", np.uint8), HOLE).reshape(-1, H, W)


def layout(a):
    """Klatki przycięte do rysunku, ułożone półkami: [(x, y w atlasie, x0, y0 w płótnie, szer., wys.)], wysokość atlasu."""
    out, x, y, row = [], 0, 0, 0
    for f in a:
        on = f < HOLE
        xs, ys = np.where(on.any(0))[0], np.where(on.any(1))[0]
        x0, y0, w, h = (int(xs[0]), int(ys[0]), int(np.ptp(xs)) + 1, int(np.ptp(ys)) + 1) if len(xs) else (0, 0, 1, 1)
        if x + w > WIDE:
            x, y, row = 0, y + row + 1, 0
        out.append((x, y, x0, y0, w, h))
        x, row = x + w + 1, max(row, h)
    return out, y + row


def tres(k, regs, png):
    n = len(regs)
    s = [f'[gd_resource type="SpriteFrames" load_steps={n + 2} format=3]\n',
         f'[ext_resource type="Texture2D" path="res://{png}" id="1"]\n']
    for i, (x, y, x0, y0, w, h) in enumerate(regs):
        s.append(f'[sub_resource type="AtlasTexture" id="A{i}"]\natlas = ExtResource("1")\n'
                 f"region = Rect2({x}, {y}, {w}, {h})\nmargin = Rect2({x0}, {y0}, {W - w}, {H - h})\nfilter_clip = true\n")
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
            a = re.search(r'    \{\n      "id": "reel_drum_prize_big_blood"', s).start()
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
        regs, high = layout(a)
        sheet = np.full((high, WIDE), HOLE, np.uint8)
        for f, (x, y, x0, y0, w, h) in zip(a, regs):
            sheet[y:y + h, x:x + w] = f[y0:y0 + h, x0:x0 + w]
        png = f"assets/anim/reels_drum_prize/{k}.png"
        im = Image.fromarray(sheet, "P")
        im.putpalette(LUT[:, :3].tobytes())
        im.save(ROOT / png, optimize=True, transparency=HOLE)
        assert (np.asarray(Image.open(ROOT / png).convert("RGBA"))[sheet < HOLE] == LUT[sheet[sheet < HOLE]]).all()
        tres(k, regs, png)
        ev = {e: round(v * FPS) for e, v in T.items() if e != "end"}
        still = {"jackpot": ev["out"] - 8, "schematic": ev.get("hold", 0), "big_souls": 0, "survivor": ev["out"] - 12}.get(k, 0)
        rows.append({"id": f"reel_drum_prize_{k}", "file": png, "category": "Animacje", "size": [W, H],
                     "anchor": [W // 2, H // 2], "scale": PX, "frames": n, "fps": FPS, "loop": False,
                     "hit_frame": ev["hit"], "gore": GORE.get(k, "none"), "events": {**ev, "still": still},
                     "spriteframes": f"assets/anim/reels_drum_prize/{k}.tres", "animations": [k],
                     "layer": "prize_icon", "status": "placeholder", "source": "three.js: art/v3/three/drum_prize/",
                     "note": f"pokaz wygranej wielkiego bębna: {WHAT[k]}. Te same bryły co symbole bębna (ikony/G3). Komórka {PX} px, Nearest; klatki przycięte – AtlasTexture.margin odtwarza płótno"})
        print(png, sheet.shape[1::-1], n, "kl.", f"{(ROOT / png).stat().st_size / 1024:.0f} KB,",
              f"VRAM {sheet.size * 4 / 1e6:.1f} MB", ev)
    if "manifest" in opt:
        manifest(rows)


main()
