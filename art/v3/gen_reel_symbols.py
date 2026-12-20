#!/usr/bin/env python3
"""Statyczne symbole bębnów automatu (v3, makieta zatwierdzona 16.12.2026) w skali gry.

Źródło: art/v3/reel_symbols/<id>.png (symbole makiety, px źródła panelu art/boczny.png 869 px szer.).
Skalowanie jak taśm animatora (art/anim_v3/reels_win.py: sprite_to_game + to_game): sprite wyśrodkowany w oknie pola
4 (px źródła), filtr BOX na premultiplied alfie, skala 519/869. Wyjście przycięte SYMETRYCZNIE wokół środka okna –
środek PNG = środek pola, więc statyczny sprite pokrywa się 1:1 z klatką 0 taśm `idle_*` / `win_*` (kotwica 210, 210).
Barwy (17.12.2026): rampa tokenów palety symbolu (RAMPS, pal_quant.ramp) – symbole różnią się kształtem i rampą.
Wyjście: assets/ui/reels/sym_<id>.png. Użycie: python3 art/v3/gen_reel_symbols.py

18.12.2026 (Animator, styl ikon zakładek): symbole przemalowane krokiem art/anim_v3/reels_src/restyle.py (ten sam,
którym reels_win.py maluje taśmy). Statyczny symbol = KLATKA 0 taśmy `idle_<id>` (assets/anim/reels/reels.tres,
region + margin) przycięta symetrycznie wokół środka pola (210, 210) – piksel w piksel jak taśma (jak
gen_reel_bonus_assets.py). Najpierw `python3 art/anim_v3/reels_win.py build` + `reels_bonus_paleta.py`, potem ten skrypt.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

from pal_quant import nearest, ramp, solid_alpha

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/reel_symbols"
OUT = ROOT / "assets/ui/reels"
SYMBOLS = ["blood", "soul", "skull", "key", "crown", "hourglass", "seal", "survivor"]
RAMPS = {
    "blood": ["void-deep", "scab-deep", "scab", "blood", "alarm", "bone-shade"],
    "soul": ["void-deep", "panel", "grace-dark", "grace", "bone-shade", "bone"],
    "skull": ["void-deep", "void-2", "flesh-dark", "flesh", "bone-shade", "bone"],
    "key": ["void-deep", "iron-shadow", "panel", "ash-light", "flesh-dark", "bone-shade"],
    "crown": ["void-deep", "scab-deep", "scab", "blood", "alarm", "bone"],
    "hourglass": ["void-deep", "scab-dark", "flesh-dark", "flesh", "bone-shade", "bone"],
    "seal": ["void-deep", "scab-deep", "scab-dark", "scab", "flesh-dark", "flesh"],
}
# symbole wielobarwne (17.12.2026): każdy piksel na najbliższy token z listy (Lab) zamiast jednej rampy –
# Ocalony (wzór animatora, poprawki/sym_survivor_wzor.png): ciało bone/flesh, przepaska scab, kajdany iron, aureola
# grace (zieleń łaski – tu właściwa)
NEAREST = {
    "survivor": ["void-deep", "void", "iron-shadow", "panel", "ash-light", "scab-deep", "scab-dark", "scab",
                 "flesh-dark", "flesh", "bone-shade", "bone", "grace-dark", "grace"],
}
S = 519.0 / 869.0
# środek okna pola 4 w px źródła (reels_win.py: C.window_center(4)); całkowity – siatka pikseli źródła
WIN_C = (367 + (499 - 367 + 1) / 2.0, 605 + (755 - 605 + 1) / 2.0)


def to_game(spr: Image.Image) -> Image.Image:
    a = np.asarray(spr.convert("RGBA")).astype(np.float32) / 255.0
    h, w = a.shape[:2]
    x = int(round(WIN_C[0] - w / 2.0))
    y = int(round(WIN_C[1] - h / 2.0))
    # połowa płótna gry (px) – symetrycznie wokół środka okna
    half = math.ceil(max(abs(x - WIN_C[0]), abs(x + w - WIN_C[0]), abs(y - WIN_C[1]), abs(y + h - WIN_C[1])) * S) + 2
    pad = int(half / S) + 4
    full = np.zeros((h + 2 * pad, w + 2 * pad, 4), np.float32)
    full[pad:pad + h, pad:pad + w, :3] = a[..., :3] * a[..., 3:4]
    full[pad:pad + h, pad:pad + w, 3] = a[..., 3]
    ox, oy = x - pad, y - pad  # lewy górny róg `full` w px źródła
    cx, cy = WIN_C[0] - ox, WIN_C[1] - oy
    box = (cx - half / S, cy - half / S, cx + half / S, cy + half / S)
    n = 2 * half
    ch = [np.asarray(Image.fromarray(np.ascontiguousarray(full[..., c]), "F").resize((n, n), Image.BOX, box=box))
          for c in range(4)]
    p = np.dstack(ch)
    al = np.clip(p[..., 3], 0.0, 1.0)
    rgb = np.where(al[..., None] > 1e-4, p[..., :3] / np.maximum(al[..., None], 1e-4), 0.0)
    out = np.clip(np.dstack([np.clip(rgb, 0, 1) * 255.0, al * 255.0]) + 0.5, 0, 255).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    return Image.fromarray(out, "RGBA")


TRES = ROOT / "assets/anim/reels/reels.tres"
MANIFEST_HALF = {e["id"][len("reel_sym_"):]: int(e["size"][0]) // 2
                 for e in __import__("json").loads((ROOT / "data/assets.json").read_text())["assets"]
                 if e.get("id", "").startswith("reel_sym_")} if (ROOT / "data/assets.json").exists() else {}
ANCHOR = (210, 210)


def from_idle_tapes() -> None:
    """Klatka 0 każdej pętli idle_<id> → sym_<id>.png (środek PNG = środek pola)."""
    import re
    txt = TRES.read_text()
    ext = {m.group(2): m.group(1) for m in re.finditer(
        r'\[ext_resource type="Texture2D" path="res://([^"]+)" id="(\w+)"\]', txt)}
    subs = {}
    for m in re.finditer(r'\[sub_resource type="AtlasTexture" id="(\w+)"\]\natlas = ExtResource\("(\w+)"\)\n'
                         r'region = Rect2\(([^)]*)\)\nmargin = Rect2\(([^)]*)\)', txt):
        subs[m.group(1)] = (m.group(2), [float(v) for v in m.group(3).split(",")],
                            [float(v) for v in m.group(4).split(",")])
    body = txt[txt.index("[resource]"):]
    for anim in re.split(r'\}, \{\n"frames"', body):
        nm = re.search(r'"name": &"idle_(\w+)"', anim)
        if not nm:
            continue
        sub = re.search(r'SubResource\("(\w+)"\)', anim).group(1)
        aid, reg, mar = subs[sub]
        atlas = Image.open(ROOT / ext[aid]).convert("RGBA")
        x, y, w, h = [int(v) for v in reg]
        canvas = Image.new("RGBA", (int(w + mar[2]), int(h + mar[3])))
        canvas.paste(atlas.crop((x, y, x + w, y + h)), (int(mar[0]), int(mar[1])))
        bb = canvas.getbbox()
        r = max(ANCHOR[0] - bb[0], bb[2] - ANCHOR[0], ANCHOR[1] - bb[1], bb[3] - ANCHOR[1])
        r = max(r, MANIFEST_HALF.get(nm.group(1), 0))      # rozmiar z data/assets.json bez zmian (pusty margines)
        out = canvas.crop((ANCHOR[0] - r, ANCHOR[1] - r, ANCHOR[0] + r, ANCHOR[1] + r))
        out.save(OUT / f"sym_{nm.group(1)}.png")
        print(nm.group(1), out.size)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    if "--legacy" not in __import__("sys").argv:
        from_idle_tapes()
        return
    for sid in SYMBOLS:
        g = to_game(Image.open(SRC / f"{sid}.png"))
        im = nearest(g, NEAREST[sid]) if sid in NEAREST else ramp(g, RAMPS[sid])
        im = solid_alpha(im)   # alfa 0/255 (18.12.2026): krawędź próg 0,5, zanik raster Bayera
        im.save(OUT / f"sym_{sid}.png")
        print(sid, im.size)


if __name__ == "__main__":
    main()
