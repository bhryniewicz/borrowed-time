"""Pokazy nagród z metalu (big_coin, big_scrap): klatki z render.mjs → gładkie taśmy gry (webp, filtr liniowy).
python3 -B pack.py <nagroda> DIR --mat=mat_b2 [--q=78,84] (bez --mat: wersja błyszcząca – nadpisuje taśmę gry) ; potem import Godota (pliki .import: compress/mode=2, high_quality – BC7).
Wyjście: assets/anim/reels_drum_prize/<nagroda>.webp (bryła, 1 px = 1 px gry), <nagroda>_glow.webp (łuna, ×2,4) + .tres i wpisy
`reel_drum_prize_<nagroda>[_glow]` w data/assets.json; pole `show` istniejącego wpisu zostaje (SHOW – tylko przy pierwszym)."""
import json
import re
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "demon_capsule"))
import mat_post  # noqa: E402

DIR = "assets/anim/reels_drum_prize"
FPS, WIDE, PAD = 30, 4096, 2
NOTE = {"big_coin": "pokaz dużych monet: wielka moneta z czaszką wbija się na sztorc, wiruje, spod niej bije fontanna monet i spada w stos (fizyka)",
        "big_scrap": "pokaz dużej liczby Zaworów: dziewięć czerwonych kół spada jedno na drugie, dziesiąte, największe, siada na szczycie i się zakręca (fizyka)"}
SHOW = {"big_coin": {"fly": 0, "accent": "gold", "shake": [["drop", 3, 0.12], ["hit", 6, 0.26], ["land", 3, 0.14]], "win": "big_sand", "fade": True,
                     "cues": [["coin_toss_land", "drop", 0, 0], ["skill_blood_rain_hit", "hit", 0, 0], ["skill_blood_rain_hit", "land", 0, -5], ["alembic_land", "out", 0, -5]]},
        "big_scrap": {"fly": 0, "accent": "alarm", "shake": [["drop1", 2, 0.08], ["drop2", 2, 0.08], ["drop3", 3, 0.10], ["hit", 7, 0.26]], "fade": True,
                      "cues": [["machine_resonance_cage_hit", "drop1", 0, 0], ["machine_horn_crusher_hit", "drop2", 0, 0], ["machine_resonance_cage_hit", "drop3", 0, 1],
                               ["trap_mech_place", "hit", 0, 0], ["skill_repair_hit", "hit", 0.08, -4], ["alembic_land", "out", 0, -5]]}}
TAPES = {"": dict(src="body", size=(1000, 1000), scale=1, bloom=5), "_glow": dict(src="glow", size=(500, 400), scale=2.4, bloom=0)}


def load(p, size, bloom, mat=None):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    if mat:  # promień wygładzenia presetu liczony jest dla renderu ×2, a ten jest 1:1
        a, bloom = mat_post.finish(cv2.resize(a, (size[0] * 2, size[1] * 2), interpolation=cv2.INTER_LINEAR), size, mat), 0
    else:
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
    """Klatki przycięte do bloków 4×4 i ułożone na półkach od najwyższych – atlas ma być jak najniższy."""
    box = []
    for f in fr:
        on = f[..., 3] > 2
        ys, xs = np.where(on.any(1))[0], np.where(on.any(0))[0]
        h0, w0 = on.shape
        x0, y0 = (max(0, xs[0] - PAD) // 4 * 4, max(0, ys[0] - PAD) // 4 * 4) if len(xs) else (0, 0)
        x1, y1 = (min(w0, xs[-1] + 1 + PAD), min(h0, ys[-1] + 1 + PAD)) if len(xs) else (4, 4)
        box.append((int(x0), int(y0), int(min(-(-(x1 - x0) // 4) * 4, w0 - x0)), int(min(-(-(y1 - y0) // 4) * 4, h0 - y0))))
    out, shelves, high = [None] * len(fr), [], 0
    for i in sorted(range(len(fr)), key=lambda k: (-box[k][3], -box[k][2])):
        x0, y0, w, h = box[i]
        s = next((s for s in shelves if s[0] + w <= WIDE), None)
        if s is None:
            s = [0, high]
            shelves.append(s)
            high += -(-h // 4) * 4
        out[i] = (s[0], s[1], x0, y0, w, h)
        s[0] += -(-w // 4) * 4
    return out, high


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
    prize, raw = sys.argv[1], Path(sys.argv[2])
    qs = next((a[4:] for a in sys.argv if a.startswith("--q=")), "78,84").split(",")
    mat = next((a[6:] for a in sys.argv if a.startswith("--mat=")), "")
    ev = json.loads((raw / "events.json").read_text())
    n = ev.pop("end")
    old = {e["id"]: e for e in json.loads((ROOT / "data/assets.json").read_text())["assets"]}
    for (tail, t), q in zip(TAPES.items(), qs):
        k, size = prize + tail, t["size"]
        fr = [load(raw / f"{i:03d}_{t['src']}.png", size, t["bloom"], mat_post.preset(mat) if mat and not tail else None) for i in range(n)]
        regs, high = layout(fr)
        sheet = np.zeros((high, WIDE, 4), np.uint8)
        for f, (x, y, x0, y0, w, h) in zip(fr, regs):
            sheet[y:y + h, x:x + w] = f[y0:y0 + h, x0:x0 + w]
        p = ROOT / DIR / f"{k}.webp"
        Image.fromarray(sheet).save(p, quality=int(q), alpha_quality=95, method=5, exact=True)
        tres(k, regs, size)
        e = {"id": f"reel_drum_prize_{k}", "file": f"{DIR}/{k}.webp", "category": "Animacje", "size": list(size), "anchor": [size[0] // 2, size[1] // 2],
             "scale": t["scale"], "filter": "linear", "frames": n, "fps": FPS, "loop": False, "hit_frame": ev["hit"], "gore": "none"}
        if not tail:
            was = old.get(e["id"], {})
            e["events"] = ev
            e["show"] = was["show"] if was.get("filter") == "linear" else SHOW[prize]  # dźwięki i światło – zostają z manifestu
        note = NOTE[prize] + ". Gładki render, filtr liniowy; klatki przycięte – AtlasTexture.margin odtwarza płótno" if not tail else f"łuna, snopy, cień na posadzce i kurz pod `reel_drum_prize_{prize}`: ten sam czas i środek"
        e.update({"spriteframes": f"{DIR}/{k}.tres", "animations": [k], "layer": "prize_icon", "status": "placeholder",
                  "source": f"three.js: art/v3/three/bonus_prizes/{prize}/" + (f" (preset {mat})" if mat else ""), "note": note})
        manifest(e)
        print(k, sheet.shape[1::-1], n, "kl.", f"{p.stat().st_size / 1e6:.2f} MB, BC7 {sheet.size / 4 / 1e6:.1f} MB", ev)


if __name__ == "__main__":
    main()
