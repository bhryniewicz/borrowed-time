#!/usr/bin/env python3
"""Symbole zaklęć automatu bitewnego (24.12.2026, ROBOCZE): `mark` – rozżarzone żelazo do piętnowania (Piętno),
`repair` – klucz płaski z czerwoną nakrętką i iskrami (Naprawa, 25.12.2026). Rozruch i Wybuch: gen_icons_painted.py g2.
Nadgodziny (`sym_overtime`), Piorun (`sym_bolt`) i Krwawy deszcz (`sym_rain`) robi gen_skill_symbols.py.
Ta sama kreska co reszta symboli: komórka 3 px, płótno 28×28 komórek, tokeny palety, obrys `void` 1 komórka
(gen_symbols_pixel.art / place). Rysunek zapisany też jako mapa: art/v3/three/pixel_maps/<nazwa>.txt.
Użycie (z katalogu repo): python3 art/v3/gen_spell_symbols.py ; potem godot --headless --import"""
import math
from pathlib import Path

import gen_symbols_pixel as gs

MARK = """
.....rRRRRRr.....
...rRRBBBBRRRr...
..rRBBRRRRRBRRr..
.rRBRr.....rRRRr.
.RBRRRr...rRRRRR.
rRBrrRBr.rBRrrRRr
RBR...rBRBr...RRR
RBR....RBR....RRr
RRR...rBRBr...RRr
rRRrrRBr.rBRrrRrr
.RRRRRr...rRRRrr.
.rRRRr.....rRrrD.
..rRRRRRRRRRrrD..
...DrrrrrrrrrD...
.....DDbFFDD.....
.......baA.......
.......baA.......
.......baA.......
......BbFff......
......bFffD......
......bFffD......
......bFffD......
......FfffD......
"""


def repair() -> str:
    """Klucz płaski po skosie: szczęki u góry z prawej trzymają czerwoną nakrętkę, na dole oczko, iskry przy szczękach."""
    n = 24
    g = [["."] * n for _ in range(n)]
    s2 = math.sqrt(2)
    for y in range(n):
        for x in range(n):
            u = ((x - 11.5) - (y - 11.5)) / s2  # wzdłuż klucza (w prawo w górę)
            v = ((x - 11.5) + (y - 11.5)) / s2  # w poprzek; ujemne = od światła
            head = math.hypot(u - 8.0, v) <= 6.3 and not (u > 6.6 and abs(v) < 2.7)
            ring = 1.7 < math.hypot(u + 11.0, v) <= 4.3
            if head or ring or (-8.5 < u < 4.0 and abs(v) <= 2.2):
                w = v if not ring else v * 0.7
                g[y][x] = "B" if w < -1.2 else ("b" if w < 0.6 else ("F" if w < 2.8 else "f"))
            elif math.hypot(u - 9.0, v) <= 2.3:
                g[y][x] = "R" if v < 0.4 else "r"
    for x, y, k in ((9, 1, "B"), (9, 0, "R"), (8, 1, "R"), (10, 1, "R"), (9, 2, "R"), (6, 5, "R"), (22, 14, "B"),
                    (22, 13, "R"), (22, 15, "R"), (21, 14, "R"), (23, 14, "R"), (18, 17, "R")):
        g[y][x] = k
    return "\n".join("".join(r) for r in g)


DRAW = {"mark": MARK.strip("\n"), "repair": repair()}
for name, text in DRAW.items():
    Path(f"art/v3/three/pixel_maps/{name}.txt").write_text(text + "\n")
    gs.FULL["_"] = text
    gs.place(gs.art("_"), 28, 28, 3).save(f"assets/ui/reels/sym_{name}.png")
