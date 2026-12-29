"""Światło łaski Ocalonego: natężenia z render.mjs → malowane taśmy gry (gładkie, alfa miękka, filtr liniowy).
python3 pack.py DIR --arkusz=plik.png | --gra   (potem godot --headless --import)
Barwy tylko z tokenów (grace-dark → grace → bone); snopy i dym dostają ślad pędzla (przesunięcie po szumie i miękkie
stopnie tonu), iskry i wstęgi zostają ostre. Wyjście: assets/anim/reels_drum_prize/survivor_light_{back,front}.webp + .tres."""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/anim/reels_drum_prize"
W, H, COLS = 704, 512, 8
FROM, FPS, SCALE = 27, 30, 1.875  # klatka taśmy dłoni, od której gra światło; 704×1,875 = 1320 px = płótno dłoni
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
rgb = lambda n: np.array([int(TOK[n][k:k + 2], 16) for k in (1, 3, 5)], float)
RAMP_V = [0.0, 0.30, 0.72, 1.25, 1.9]
RAMP_C = [rgb("grace-dark"), rgb("grace-dark") * 0.6 + rgb("grace") * 0.4, rgb("grace"), rgb("grace") * 0.45 + rgb("bone") * 0.55, rgb("bone")]


def noise(seed, s):
    n = gaussian_filter(np.random.default_rng(seed).standard_normal((H, W)), s, mode="wrap")
    return n / n.std()


def brush(v, i):
    """Ślad pędzla: tony snopów schodzą miękkimi, nierównymi stopniami (szum zmienia się co 3 klatki)."""
    k = i // 3
    y, x = np.mgrid[0:H, 0:W].astype(float)
    v = map_coordinates(v, [y + 0.9 * noise(1, 9), x + 0.9 * noise(2, 9)], order=1, mode="nearest")
    q = v * 7.0 + 0.30 * noise(k + 201, 4) * np.clip(v * 3, 0, 1)
    f = q - np.floor(q)
    st = (np.floor(q) + np.clip((f - 0.30) / 0.40, 0, 1)) / 7.0
    m = 0.5 * np.clip(v * 4 - 0.2, 0, 1)  # słabe światło zostaje gładkie
    return np.maximum(v * (1 - m) + st * m, 0)


def paint(v, cap):
    a = np.clip(1 - np.exp(-1.5 * v), 0, 1) * cap
    c = np.stack([np.interp(v, RAMP_V, [r[k] for r in RAMP_C]) for k in range(3)], -1)
    return np.concatenate([c, a[..., None] * 255], -1).round().clip(0, 255).astype(np.uint8)


def frames(raw):
    for p in sorted(raw.glob("*.raw")):
        i = int(p.stem)
        v = (np.fromfile(p, np.uint8).reshape(H, W, 3) / 255.0) ** 2 * 4
        glow = lambda c: v[..., c] + 0.30 * gaussian_filter(v[..., c], 5) + 0.22 * gaussian_filter(v[..., c], 14)
        yield i, paint(brush(v[..., 0], i) + 0.10 * gaussian_filter(v[..., 0], 12) + glow(1), 0.94), paint(glow(2), 0.96)


def tres(name, n):
    s = [f'[gd_resource type="SpriteFrames" load_steps={n + 2} format=3]\n',
         f'[ext_resource type="Texture2D" path="res://assets/anim/reels_drum_prize/{name}.webp" id="1"]\n']
    s += [f'[sub_resource type="AtlasTexture" id="A{i}"]\natlas = ExtResource("1")\n'
          f"region = Rect2({i % COLS * W}, {i // COLS * H}, {W}, {H})\nfilter_clip = true\n" for i in range(n)]
    fr = ", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("A{i}")\n}}' for i in range(n))
    s.append(f'[resource]\nanimations = [{{\n"frames": [{fr}],\n"loop": false,\n"name": &"{name}",\n"speed": {FPS}.0\n}}]\n')
    (OUT / f"{name}.tres").write_text("\n".join(s))


def manifest(name, n, what):
    e = {"id": f"reel_drum_prize_{name}", "file": f"assets/anim/reels_drum_prize/{name}.webp", "category": "Animacje",
         "size": [W, H], "anchor": [W // 2, H // 2], "scale": SCALE, "filter": "linear", "frames": n, "fps": FPS, "loop": False,
         "from_frame": FROM, "gore": "none", "spriteframes": f"assets/anim/reels_drum_prize/{name}.tres", "animations": [name],
         "layer": "prize_icon", "status": "placeholder", "source": "three.js: art/v3/three/survivor_light/", "note": what}
    p = ROOT / "data/assets.json"
    s = p.read_text()
    body = "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
    at = re.search(r'    \{\n      "id": "%s".*?\n    \}' % e["id"], s, re.S)
    if at:
        s = s[:at.start()] + body + s[at.end():]
    else:
        a = re.search(r'    \{\n      "id": "reel_drum_prize_survivor"', s).start()
        s = s[:a] + body + ",\n" + s[a:]
    json.loads(s)
    p.write_text(s)


def main():
    raw, opt = Path(sys.argv[1]), dict((a[2:].split("=", 1) + [""])[:2] for a in sys.argv[2:])
    fr = list(frames(raw))
    if "arkusz" in opt:
        rows = (len(fr) + 3) // 4
        im = Image.new("RGBA", (4 * W, rows * H), (22, 21, 28, 255))
        for k, (_, b, f) in enumerate(fr):
            for a in (b, f):
                im.alpha_composite(Image.fromarray(a), (k % 4 * W, k // 4 * H))
        im.convert("RGB").save(opt["arkusz"])
        return
    n = len(fr)
    for name, c, what in (("survivor_light_back", 1, "światło łaski za dłońmi Ocalonego: snopy, aureola, fala, iskry"),
                          ("survivor_light_front", 2, "światło łaski przed dłońmi Ocalonego: wstęgi i iskry")):
        im = np.zeros(((n + COLS - 1) // COLS * H, COLS * W, 4), np.uint8)
        for k, f in enumerate(fr):
            im[k // COLS * H:(k // COLS + 1) * H, k % COLS * W:(k % COLS + 1) * W] = f[c]
        p = OUT / f"{name}.webp"
        Image.fromarray(im).save(p, quality=92, method=1)
        tres(name, n)
        manifest(name, n, what + " (gładkie, malowane, tylko tokeny grace/grace-dark/bone). Gra od klatki `from_frame` taśmy dłoni; środek = środek taśmy")
        print(p.name, im.shape[1::-1], f"{p.stat().st_size / 1024:.0f} KB, BC3 {im.size / 4 / 1e6:.1f} MB")


main()
