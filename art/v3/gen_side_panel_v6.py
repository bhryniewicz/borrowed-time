#!/usr/bin/env python3
"""Prawy panel Piwnicy v6 (14.12.2026) z obrazu autora `docs/research/boczny.png` (869×1810, gotycki automat
z dźwignią, puste wnęki 3×3, pusta tabliczka czasu, ikony walut bez liczb).

Obraz skalowany do wysokości 1080 (519 px szer.). Ikony walut przesunięte w górę ramki, żeby pod nimi zmieściła się
liczba rysowana przez grę. Wnęki 3×3 puste – ikony kategorii rysuje gra (CategoryCard). Wyjście:
assets/ui/side_panel/v6/side-panel-{frame,top,fill,bottom}.png + side-panel-slots.json (sloty w px panelu).

Użycie: python3 art/v3/gen_side_panel_v6.py [ścieżka_do_obrazu]
"""
import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "docs/research/boczny.png"
OUT = ROOT / "assets/ui/side_panel/v6"
H = 1080
TOP_H, FILL_H = 956, 24

# Ikony walut w pikselach źródła (x0, y0, x1, y1) i przesunięcie w górę.
CUR_ICONS = [(225, 1200, 310, 1305), (393, 1200, 478, 1305), (548, 1195, 658, 1310)]
CUR_LIFT = 26

# Sloty w pikselach źródła [x, y, w, h]; skalowane do panelu.
SLOTS_SRC = {
    "hourglass": [330, 120, 210, 190],  # łuk z czaszką – bez klepsydry (_no_hourglass), podpowiedź czasu
    "timer": [278, 1028, 322, 94],
    "cur_blood": [190, 1278, 158, 62],
    "cur_souls": [358, 1278, 158, 62],
    "cur_slots": [525, 1278, 162, 62],
    "years_strip": [200, 1356, 476, 18],
    "envelopes": [192, 412, 146, 170],
    "helpers": [358, 412, 148, 170],
    "build": [526, 412, 147, 170],
    "schematics": [192, 598, 146, 164],
    "perk_tree": [358, 598, 148, 164],
    "demon": [526, 598, 147, 164],
    "backroom": [358, 778, 148, 167],
}


def median_color(im: Image.Image, box: tuple) -> tuple:
    px = sorted(im.crop(box).getdata(), key=lambda c: sum(c[:3]))
    return px[len(px) // 2]


def main() -> None:
    im = Image.open(SRC).convert("RGBA")
    for x0, y0, x1, y1 in CUR_ICONS:
        icon = im.crop((x0, y0, x1, y1))
        bg = median_color(im, (x0, y1 + 2, x1, y1 + 10))
        im.paste(bg, (x0, y0, x1, y1))
        mask = Image.eval(icon.convert("L"), lambda v: 255 if v > 0 else 0)
        # tło ramki nie jest przezroczyste – wycinamy tylko piksele odbiegające od tła
        diff = [255 if sum(abs(a - b) for a, b in zip(p[:3], bg[:3])) > 24 else 0 for p in icon.getdata()]
        mask.putdata(diff)
        im.paste(icon, (x0, y0 - CUR_LIFT), mask)
    s = H / im.height
    w = round(im.width * s)
    big = im.resize((w, H), Image.LANCZOS)
    OUT.mkdir(parents=True, exist_ok=True)
    big.save(OUT / "side-panel-frame.png")
    big.crop((0, 0, w, TOP_H)).save(OUT / "side-panel-top.png")
    big.crop((0, TOP_H - FILL_H, w, TOP_H)).save(OUT / "side-panel-fill.png")
    big.crop((0, TOP_H, w, H)).save(OUT / "side-panel-bottom.png")
    slots = {k: [round(v * s) for v in r] for k, r in SLOTS_SRC.items()}
    slots["_note"] = "wygenerowane przez art/v3/gen_side_panel_v6.py – [x, y, w, h] względem lewego górnego rogu panelu"
    slots["_width"] = w
    slots["_baked_cur_icons"] = True
    slots["_no_hourglass"] = True
    slots["_pieces"] = {"top_h": TOP_H, "fill_h": FILL_H, "bottom_h": H - TOP_H}
    (OUT / "side-panel-slots.json").write_text(json.dumps(slots, indent=1, ensure_ascii=False) + "\n")
    print(f"{w}×{H} → {OUT}")


if __name__ == "__main__":
    main()
