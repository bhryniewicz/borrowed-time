"""M10 (Grafik): ikony premii drzewka Maszyny 16×16 wycięte 1:1 z arkusza systemu designu
`docs/grafika/assets/Machine/machine-hd-icons.png` (ikony ×6, siatka kart 378 px, wiersze co 108 px).
Każda komórka 6×6 → 1 piksel; kolor → najbliższy token palety (art/palette.json); tło karty → przezroczyste.
Wynik: art/src/icon_cog_<slug>.json (format grid_to_png.py). Uruchom: python3 art/upgrade_tree/extract_icons.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SHEET = ROOT / "docs/grafika/assets/Machine/machine-hd-icons.png"
X0 = [78, 456, 834, 1212]
Y0 = [260, 368, 476, 584, 692]
# (kolumna, wiersz) → slug ikony (perki/02: icon_cog_<slug>)
CELLS = {
    (0, 0): "bellows", (0, 1): "oilcan", (0, 2): "crank", (0, 3): "flywheel", (0, 4): "iron_heart",
    (1, 0): "lever", (1, 1): "keenedge", (1, 2): "weight", (1, 3): "coil", (1, 4): "iron_jaws",
    (2, 0): "chain", (2, 1): "meathook", (2, 2): "lurelamp", (2, 3): "dragnet",
    # FLOOR v2 (grate/bucket/funnel/cistern) – tory zastąpione w D3 (TROPHY %/SURVIVOR %/ALEMBIC TIME/CRUCIBLE)
}
LETTER = {"void": "V", "void-2": "v", "panel": "A", "ash-light": "a", "bone": "B", "bone-shade": "b",
          "flesh": "F", "flesh-dark": "f", "alarm": "R", "blood": "r", "scab": "D", "grace": "G", "grace-dark": "g"}


def palette() -> dict[str, tuple[int, int, int]]:
    data = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
    return {n: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for n, v in data["colors"].items() if n in LETTER}


def main() -> None:
    pal = palette()
    im = Image.open(SHEET).convert("RGB")
    px = im.load()
    bg = px[100, 250]
    for (c, r), slug in CELLS.items():
        rows = []
        for j in range(16):
            row = ""
            for i in range(16):
                p = px[X0[c] + i * 6 + 3, Y0[r] + j * 6 + 3]
                if p == bg:
                    row += "."
                    continue
                name = min(pal, key=lambda n: sum((a - b) ** 2 for a, b in zip(pal[n], p)))
                row += LETTER[name]
            rows.append(row)
        used = {ch for row in rows for ch in row}
        legend = {".": None}
        legend.update({LETTER[n]: n for n in LETTER if LETTER[n] in used})
        data = {"id": f"icon_cog_{slug}", "out": f"assets/sprites/upgrade_tree/icon_cog_{slug}.png",
                "note": "M10: wycięte 1:1 z machine-hd-icons.png (system designu, Machine) – placeholder",
                "legend": legend, "frames": [rows]}
        (ROOT / "art/src" / f"icon_cog_{slug}.json").write_text(
            json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print(slug, "".join(rows).count("."))


if __name__ == "__main__":
    main()
