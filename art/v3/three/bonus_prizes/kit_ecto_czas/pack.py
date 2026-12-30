"""Gładkie pokazy Ektoplazmy i Czasu: klatki z render.mjs → taśma gry (webp, filtr liniowy) i łuna pod nią.
python3 pack.py <id> DIR ; potem import Godota (.import: compress/mode=2, high_quality – BC7; tworzy go ten skrypt).
Klatki z `--mat=mat_b2` dostają obróbkę matową. UWAGA: klatki bez presetu nadpisują taśmę gry wersją lśniącą.
Wyjście: assets/anim/reels_drum_prize/<id>.webp (1 px = 1 px gry), <id>_glow.webp (×2,4) + .tres i wpisy manifestu (tylko te dwa; `show` zostaje)."""
import json
import re
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "demon_capsule"))
import mat_post  # noqa: E402  obróbka presetów matowych

DIR = "assets/anim/reels_drum_prize"
FPS, WIDE, PAD = 30, 4096, 2
PRIZES = {
    "big_souls": dict(size=(1400, 880), q=80, note="duża Ektoplazma (wielki bęben): firmowa ssawka Undevil Inc. wjeżdża z boku, wir wciąga zielonego duszka, "
                      "zbiornik napełnia się świecącą Ektoplazmą po brzeg i kipi", glow="łuna zbiornika, wir i para za ssawką"),
    "big_sand": dict(size=(1000, 880), q=84, note="duży czas (wielki bęben): zegarek kieszonkowy spada na łańcuszku, koperta odskakuje, wskazówki pędzą i stają na dwunastej, "
                     "błysk, fala i złoty piasek od tarczy", glow="złota łuna, fala i pył za zegarkiem")}


def load(p, size, bloom, mat=None):
    """`mat` – preset matowy (mat_post): kontur i wygładzenie malarskie zamiast poświaty; tylko bryła."""
    a = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    a = mat_post.finish(a, size, mat) if mat else cv2.resize(a, size, interpolation=cv2.INTER_AREA)
    if bloom and not mat:  # miękka poświata najjaśniejszych miejsc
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
    """Klatki na półkach od najwyższej, każda na pierwszą półkę z miejscem."""
    box = []
    for f in fr:
        on = f[..., 3] > 2
        ys, xs = np.where(on.any(1))[0], np.where(on.any(0))[0]
        h0, w0 = on.shape
        x0, y0 = (max(0, xs[0] - PAD) // 4 * 4, max(0, ys[0] - PAD) // 4 * 4) if len(xs) else (0, 0)
        x1, y1 = (min(w0, xs[-1] + 1 + PAD), min(h0, ys[-1] + 1 + PAD)) if len(xs) else (4, 4)
        w, h = int(-(-(x1 - x0) // 4) * 4), int(-(-(y1 - y0) // 4) * 4)  # bloki 4×4 kompresji nie dzielą klatek
        w, h = min(w, w0 - x0), min(h, h0 - y0)
        box.append((int(x0), int(y0), w, h))
    out, shelves, high = [None] * len(box), [], 0
    for i in sorted(range(len(box)), key=lambda i: (-box[i][3], -box[i][2])):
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
    i, j = (at.start(), at.end()) if at else [re.search(r'    \{\n      "id": "%s"' % e["id"].removesuffix("_glow"), s).start()] * 2
    s = s[:i] + body + ("" if at else ",\n") + s[j:]
    json.loads(s)
    p.write_text(s)


def main():
    pid, raw = sys.argv[1], Path(sys.argv[2])
    z = PRIZES[pid]
    ev = json.loads((raw / "events.json").read_text())
    n = ev.pop("end")
    name = (raw / "preset.txt").read_text().strip() if (raw / "preset.txt").exists() else ""  # z render.mjs --mat
    mat = mat_post.preset(name) if name else None
    old = {e["id"]: e for e in json.loads((ROOT / "data/assets.json").read_text())["assets"]}
    for k, src, size, scale, q, bloom, note in [(pid, "body", z["size"], 1, z["q"], 4, z["note"]), (pid + "_glow", "glow", (500, 400), 2.4, 86, 0, z["glow"])]:
        fr = [load(raw / f"{i:03d}_{src}.png", size, bloom, mat if src == "body" else None) for i in range(n)]
        regs, high = layout(fr)
        assert high <= 8192, high
        sheet = np.zeros((high, WIDE, 4), np.uint8)
        for f, (x, y, x0, y0, w, h) in zip(fr, regs):
            sheet[y:y + h, x:x + w] = f[y0:y0 + h, x0:x0 + w]
        p = ROOT / DIR / f"{k}.webp"
        Image.fromarray(sheet).save(p, quality=q, alpha_quality=95, method=5, exact=True)
        imp = p.with_name(p.name + ".import")
        if not imp.exists():  # ustawienia jak w kapsule; uid i ścieżki dopisze import
            s = (ROOT / DIR / "survivor.webp.import").read_text()
            imp.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n' + s[s.index("[params]"):])
        tres(k, regs, size)
        e = {"id": f"reel_drum_prize_{k}", "file": f"{DIR}/{k}.webp", "category": "Animacje", "size": list(size), "anchor": [size[0] // 2, size[1] // 2],
             "scale": scale, "filter": "linear", "frames": n, "fps": FPS, "loop": False, "hit_frame": ev["hit"], "gore": "none"}
        if k == pid:
            e["events"] = ev
            e["show"] = old[e["id"]]["show"]  # dźwięki, światło, wstrząsy – ręcznie w manifeście
        e.update({"spriteframes": f"{DIR}/{k}.tres", "animations": [k], "layer": "prize_icon", "status": "placeholder",
                  "source": f"three.js: art/v3/three/bonus_prizes/{pid}/" + (f" (preset {name})" if name else ""), "note": note})
        manifest(e)
        print(k, sheet.shape[1::-1], n, "kl.", f"{p.stat().st_size / 1e6:.2f} MB", ev)


if __name__ == "__main__":
    main()
