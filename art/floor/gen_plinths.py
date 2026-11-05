"""Bryły (podesty) Maszyn 2 i 4 Gniazd – Q-132 c, M7 faza B (Grafik).

Podest roboczy pod Maszyną 2 Gniazd (2 komórki w rzędzie) i 4 Gniazd (2×2): żelazna płyta w widoku 3/4 z góry
(blacha z nitami, spoiny `void-2`, światło z lewej-góry – górna i lewa krawędź `ash-light`), przednia ściana
`void-2` z żebrami i ditherem `void` ku dołowi, obrys 1 px `void`, pod spodem cień z ditheru. Bez krwi (bez
`_reduced`). Rampa żelaza: void → void-2 → panel → ash-light, blik flesh-dark (nity).
Wyjście: art/src/plinth_2.json (96×48), art/src/plinth_4.json (96×96) → tools/art/grid_to_png.py.
Użycie: python3 art/floor/gen_plinths.py && python3 tools/art/grid_to_png.py art/src/plinth_2.json --preview 4 …
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LEGEND = {".": None, "V": "void", "v": "void-2", "A": "panel", "a": "ash-light", "f": "flesh-dark"}
W = 96
FRONT = 11  # wysokość przedniej ściany (px grafiki)


def plinth(h: int, plates_y: int) -> list[str]:
    g = [["." for _ in range(W)] for _ in range(h)]
    top_end = h - FRONT - 3  # ostatni wiersz blatu
    for y in range(h - 1):
        for x in range(W):
            g[y][x] = "V"
    # blat: panel, krawędź górna i lewa ash-light, prawa i dolna (przy krawędzi) void-2 z ditherem
    for y in range(1, top_end + 1):
        for x in range(1, W - 1):
            c = "A"
            if y == 1 or x == 1:
                c = "a"
            elif x == W - 2:
                c = "v"
            elif x >= W - 5 and (x + y) % 2 == 0:
                c = "v"  # cień z prawej (dither)
            g[y][x] = c
    # spoiny płyt: pionowa w środku, poziome co plates_y
    for y in range(2, top_end + 1):
        g[y][W // 2] = "v"
        g[y][W // 2 + 1] = "a"
    for py in range(plates_y, top_end, plates_y):
        for x in range(2, W - 2):
            g[py][x] = "v"
            if py + 1 <= top_end and g[py + 1][x] == "A":
                g[py + 1][x] = "a"
    # nity w narożnikach płyt (ash-light + blik flesh-dark, cień void-2)
    xs = [5, W // 2 - 4, W // 2 + 5, W - 7]
    ys = [4] + [py + 3 for py in range(plates_y, top_end - 3, plates_y)] + [top_end - 3]
    for ry in ys:
        for rx in xs:
            g[ry][rx] = "f"
            g[ry][rx + 1] = "a"
            g[ry + 1][rx] = "a"
            g[ry + 1][rx + 1] = "v"
    # krawędź blatu (bevel): ash-light, pod nią void
    lip = top_end + 1
    for x in range(1, W - 1):
        g[lip][x] = "a" if x < W - 3 else "A"
    # przednia ściana: void-2 z żebrami panel co 12 px, ku dołowi dither void
    for y in range(lip + 1, h - 2):
        for x in range(1, W - 1):
            c = "v"
            if x % 12 in (6, 7):
                c = "A" if x % 12 == 6 else "V"
            depth = y - lip
            if depth >= FRONT - 3 and (x + y) % 2 == 0:
                c = "V"
            if x == 1:
                c = "A"
            g[y][x] = c
    # cień pod bryłą (dither, bez alfy) – ostatni wiersz
    for x in range(2, W - 1):
        g[h - 1][x] = "V" if x % 2 == 0 else "."
    g[h - 1][0] = "."
    g[h - 1][1] = "."
    g[h - 1][W - 1] = "."
    return ["".join(r) for r in g]


def write(id_: str, rows: list[str]) -> None:
    src = {"id": id_, "out": f"assets/sprites/cellar/{id_}.png", "legend": LEGEND, "frames": [rows]}
    (ROOT / "art" / "src" / f"{id_}.json").write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n")


if __name__ == "__main__":
    write("plinth_2", plinth(48, 16))
    write("plinth_4", plinth(96, 20))
