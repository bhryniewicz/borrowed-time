"""Duży pokaz złapanego demona: klatki z render.mjs → dwie gładkie taśmy gry (webp, filtr liniowy).
python3 pack.py DIR ; potem import Godota (pliki .import: compress/mode=2, high_quality – BC7).
Wyjście: assets/anim/reels_drum_prize/survivor.webp (bryła, 1 px = 1 px gry), survivor_glow.webp (łuna i dym za nią, ×2,4) + .tres
i wpisy `reel_drum_prize_survivor[_glow]` w data/assets.json (tylko one się zmieniają)."""
import json
import re
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
DIR = "assets/anim/reels_drum_prize"
FPS, WIDE, PAD = 30, 4096, 2
CUT = {*range(65, 69), *range(79, 84)}  # spokojne klatki pominięte – cały pokaz ma trwać 3,0 s (autor 30.12.2026)
TAPES = {"survivor": dict(src="body", size=(1000, 1000), scale=1, q=90, bloom=5,
                          note="duży pokaz złapanego demona (wielki bęben i linia na automacie): kapsuła się otwiera, demon spada w zieloną ciecz, plusk, "
                               "pokrywa się zatrzaskuje, kapsuła skacze i świeci. Gładki render, filtr liniowy; klatki przycięte – AtlasTexture.margin odtwarza płótno"),
         "survivor_glow": dict(src="glow", size=(500, 400), scale=2.4, q=86, bloom=0,
                               note="łuna, snopy, dym i drobiny za kapsułą (`reel_drum_prize_survivor`): ten sam czas i środek")}


def load(p, size, bloom):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    a = cv2.resize(a, size, interpolation=cv2.INTER_AREA)
    if bloom:  # miękka poświata najjaśniejszych miejsc
        hot = np.clip(a[..., :3] - 0.55, 0, 1) * 0.9
        b = 0.5 * cv2.GaussianBlur(hot, (0, 0), bloom) + 0.35 * cv2.GaussianBlur(hot, (0, 0), bloom * 3)
        b *= np.clip(cv2.GaussianBlur(a[..., 3], (0, 0), 2) * 1.5, 0, 1)[..., None]
        a[..., :3] = 1 - (1 - np.clip(a[..., :3], 0, 1)) * (1 - b)
    al = np.maximum(a[..., 3], a[..., :3].max(-1))
    al[al < 1.5 / 255] = 0
    c = a[..., :3] / np.maximum(al, 1e-4)[..., None]
    # barwa przezroczystych pikseli = barwa sąsiadów (bez ciemnych obwódek przy filtrze liniowym)
    w = (al > 0).astype(np.float32)
    soft = cv2.GaussianBlur(c * w[..., None], (0, 0), 3) / np.maximum(cv2.GaussianBlur(w, (0, 0), 3), 1e-3)[..., None]
    c = np.where(w[..., None] > 0, c, soft)
    return (np.dstack([c, al]) * 255).round().clip(0, 255).astype(np.uint8)


def layout(fr):
    out, x, y, row = [], 0, 0, 0
    for f in fr:
        on = f[..., 3] > 2
        ys, xs = np.where(on.any(1))[0], np.where(on.any(0))[0]
        h0, w0 = on.shape
        x0, y0 = (max(0, xs[0] - PAD) // 4 * 4, max(0, ys[0] - PAD) // 4 * 4) if len(xs) else (0, 0)
        x1, y1 = (min(w0, xs[-1] + 1 + PAD), min(h0, ys[-1] + 1 + PAD)) if len(xs) else (4, 4)
        w, h = int(-(-(x1 - x0) // 4) * 4), int(-(-(y1 - y0) // 4) * 4)  # bloki 4×4 kompresji nie dzielą klatek
        w, h = min(w, w0 - x0), min(h, h0 - y0)
        if x + w > WIDE:
            x, y, row = 0, y + row, 0
        out.append((x, y, int(x0), int(y0), w, h))
        x, row = x + -(-w // 4) * 4, max(row, -(-h // 4) * 4)
    return out, y + row


def tres(k, regs, size):
    n = len(regs)
    s = [f'[gd_resource type="SpriteFrames" load_steps={n + 2} format=3]\n', f'[ext_resource type="Texture2D" path="res://{DIR}/{k}.webp" id="1"]\n']
    s += [f'[sub_resource type="AtlasTexture" id="A{i}"]\natlas = ExtResource("1")\nregion = Rect2({x}, {y}, {w}, {h})\n'
          f"margin = Rect2({x0}, {y0}, {size[0] - w}, {size[1] - h})\nfilter_clip = true\n" for i, (x, y, x0, y0, w, h) in enumerate(regs)]
    fr = ", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("A{i}")\n}}' for i in range(n))
    s.append(f'[resource]\nanimations = [{{\n"frames": [{fr}],\n"loop": false,\n"name": &"{k}",\n"speed": {FPS}.0\n}}]\n')
    (ROOT / DIR / f"{k}.tres").write_text("\n".join(s))


def manifest(e):
    p = ROOT / "data/assets.json"
    s = p.read_text()
    body = "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
    at = re.search(r'    \{\n      "id": "%s".*?\n    \}' % e["id"], s, re.S)
    i, j = (at.start(), at.end()) if at else [re.search(r'    \{\n      "id": "reel_drum_prize_survivor"', s).start()] * 2
    s = s[:i] + body + ("" if at else ",\n") + s[j:]
    json.loads(s)
    p.write_text(s)


def main():
    raw = Path(sys.argv[1])
    ev = json.loads((raw / "events.json").read_text())
    keep = [i for i in range(ev.pop("end")) if i not in CUT]
    n, ev = len(keep), {k: keep.index(v) for k, v in ev.items()}
    old = {e["id"]: e for e in json.loads((ROOT / "data/assets.json").read_text())["assets"]}
    for k, t in TAPES.items():
        size = t["size"]
        fr = [load(raw / f"{i:03d}_{t['src']}.png", size, t["bloom"]) for i in keep]
        regs, high = layout(fr)
        sheet = np.zeros((high, WIDE, 4), np.uint8)
        for f, (x, y, x0, y0, w, h) in zip(fr, regs):
            sheet[y:y + h, x:x + w] = f[y0:y0 + h, x0:x0 + w]
        p = ROOT / DIR / f"{k}.webp"
        Image.fromarray(sheet).save(p, quality=t["q"], alpha_quality=95, method=5, exact=True)
        tres(k, regs, size)
        e = {"id": f"reel_drum_prize_{k}", "file": f"{DIR}/{k}.webp", "category": "Animacje", "size": list(size), "anchor": [size[0] // 2, size[1] // 2],
             "scale": t["scale"], "filter": "linear", "frames": n, "fps": FPS, "loop": False, "hit_frame": ev["hit"], "gore": "none"}
        if k == "survivor":
            e["events"] = {**ev, "still": ev["out"] - 5}
            e["show"] = old[e["id"]]["show"]  # dźwięki, lot, światło – zostają z manifestu
        e.update({"spriteframes": f"{DIR}/{k}.tres", "animations": [k], "layer": "prize_icon", "status": "placeholder",
                  "source": "three.js: art/v3/three/demon_capsule/", "note": t["note"]})
        manifest(e)
        print(k, sheet.shape[1::-1], n, "kl.", f"{p.stat().st_size / 1e6:.2f} MB, BC7 {sheet.size / 4 / 1e6:.1f} MB", ev)


if __name__ == "__main__":
    main()
