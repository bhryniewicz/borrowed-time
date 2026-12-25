#!/usr/bin/env python3
"""Symbole zaklęć automatu bitewnego (24.12.2026, ROBOCZE): `mark` – rozżarzone żelazo do piętnowania (Piętno),
`frenzy` – zębatka z podwójną strzałką (Rozruch), `blast` – bomba z iskrą (Wybuch), `repair` – klucz płaski
z czerwoną nakrętką i iskrami (Naprawa, 25.12.2026).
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


def frenzy() -> str:
    """Zębatka 23×23: 8 zębów, tarcza w popiele, w środku podwójna strzałka w górę."""
    n = 23
    c = n // 2
    out = []
    for y in range(n):
        row = ""
        for x in range(n):
            dx, dy = x - c, y - c
            r = math.hypot(dx, dy)
            a = (math.degrees(math.atan2(dy, dx)) + 360) % 45
            tooth = min(a, 45 - a) * math.radians(1) * max(r, 1) < 2.0
            light = -dx - dy  # światło z lewej-góry
            ch = "."
            if r <= 9.2 or (r <= 11.4 and tooth):
                ch = "B" if light > 5 else ("b" if light > -5 else "F")
                if r <= 7.3:
                    ch = "A"
                elif r <= 8.0 and light < 0:
                    ch = "f"
            row += ch
        out.append(list(row))
    for top, key in ((5, "R"), (11, "r")):  # dwie strzałki, górna jaśniejsza
        for k in range(6):
            for t in range(3):
                y = top + k + t
                for x in (c - k, c + k):
                    if math.hypot(x - c, y - c) <= 7.0:
                        out[y][x] = key
    return "\n".join("".join(r) for r in out)


def blast() -> str:
    """Bomba: żelazna kula z blikiem, szyjka, lont i iskra."""
    w, h = 22, 23
    g = [["."] * w for _ in range(h)]
    cx, cy, rad = 9, 14, 8.4
    for y in range(h):
        for x in range(w):
            dx, dy = x - cx, y - cy
            if math.hypot(dx, dy) <= rad:
                d = math.hypot(dx + 3, dy + 3)
                g[y][x] = "a" if d < 6.0 else ("A" if d < 9.4 else "W")
                if math.hypot(dx, dy) > rad - 1.1 and dx + dy < -4:
                    g[y][x] = "F"  # krawędź w świetle – kula nie ginie na ciemnym kamieniu
    for x, y in ((5, 10), (6, 10), (5, 11), (6, 9), (7, 9), (4, 11), (4, 12)):
        g[y][x] = "B"
    for x, y in ((7, 10), (5, 12), (4, 13), (8, 9)):
        g[y][x] = "b"
    for i, (x, y) in enumerate(((12, 4), (13, 4), (12, 5), (13, 5), (14, 5), (13, 6), (14, 6), (15, 6), (14, 7), (15, 7))):
        g[y][x] = "b" if i in (0, 2) else "F"
    for x, y in ((14, 3), (15, 2), (16, 2), (17, 3)):
        g[y][x] = "f"
    sx, sy = 18, 4
    for dx, dy, k in ((0, 0, "B"), (1, 0, "B"), (0, 1, "B"), (-1, 0, "R"), (0, -1, "R"), (2, 0, "R"), (1, 1, "R"),
                      (0, 2, "R"), (1, -1, "R"), (-1, 1, "R"), (3, 0, "r"), (0, 3, "r"), (0, -3, "r"), (2, -2, "r"),
                      (2, 2, "r"), (-2, 2, "r"), (0, -2, "R")):
        g[sy + dy][sx + dx] = k
    return "\n".join("".join(r) for r in g)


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


DRAW = {"mark": MARK.strip("\n"), "frenzy": frenzy(), "blast": blast(), "repair": repair()}
for name, text in DRAW.items():
    Path(f"art/v3/three/pixel_maps/{name}.txt").write_text(text + "\n")
    gs.FULL["_"] = text
    gs.place(gs.art("_"), 28, 28, 3).save(f"assets/ui/reels/sym_{name}.png")
