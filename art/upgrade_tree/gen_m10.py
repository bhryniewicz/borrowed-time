"""M10 (Grafik): siatki pikseli drzewka Maszyny – zębatki, płytki, napęd, nowe ikony premii.

Generuje art/src/<id>.json (format grid_to_png.py) – PNG robi potem:
  python3 tools/art/grid_to_png.py art/src/<id>.json --preview 8

Materiał drzewka Maszyny (README systemu: „trzy drzewka – trzy materiały”): metal, rury, zębatki. Rampa żelaza
`void` → `void-2` → `panel` → `ash-light` (blik `flesh-dark`), kupione zębatki `flesh-dark` → `flesh` → `bone-shade`
(blik `bone`). Światło z lewej-góry, obrys 1 px `void`, tylko tokeny, alfa 0/255. Wszystko robocze (placeholder).

- cog_gear_<n>_<tone> (n = 32 / 40 / 48 px; tone installed / available / locked): zębatka za płytką węzła
  (normal / notable / keystone). Kręci się tylko kupiona – taśmy `_spin` / `_spin_rev` robi Animator.
- cog_plate_<kind>[_locked] (24 / 30 / 34 px): nitowana płytka z okienkiem ikony 16×16. Pas ramki rangi (2 px; przy
  keystone dwa pasy) jest PRZEZROCZYSTY – kolor rangi (`ash-light`, `flesh-dark`, `flesh`, `blood`, `alarm`) maluje
  scena pod płytką (GearNode), tak jak ramkę tagu Kajdan. Zablokowana: okienko w paski 45° `void` / `void-2`.
- cog_hub (60×60): napęd – duża zębatka `flesh` ze szprychami i klepsydrą w środku (makieta machine-hd-screen).
- icon_cog_aureola / aureola_moneta / kociol / crucible / hub (16×16): ikony premii, których nie ma w arkuszu
  machine-hd-icons.png (SURVIVOR %, SOULS, ALEMBIC TIME, CRUCIBLE, napęd). Reszta ikon: extract_icons.py.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/src"
OUT = "assets/sprites/upgrade_tree"

LEGEND = {".": None, "V": "void", "v": "void-2", "A": "panel", "a": "ash-light", "B": "bone", "b": "bone-shade",
          "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood", "D": "scab", "G": "grace", "g": "grace-dark"}


class Canvas:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.px = [["."] * w for _ in range(h)]

    def put(self, x: int, y: int, c: str) -> None:
        if 0 <= x < self.w and 0 <= y < self.h and c != ".":
            self.px[y][x] = c

    def get(self, x: int, y: int) -> str:
        return self.px[y][x] if 0 <= x < self.w and 0 <= y < self.h else "."

    def rect(self, x: int, y: int, w: int, h: int, c: str) -> None:
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.put(i, j, c)

    def clear_rect(self, x: int, y: int, w: int, h: int) -> None:
        for j in range(y, y + h):
            for i in range(x, x + w):
                if 0 <= i < self.w and 0 <= j < self.h:
                    self.px[j][i] = "."

    def stamp(self, rows: list[str], x: int, y: int) -> None:
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                self.put(x + i, y + j, c)

    def outline(self) -> None:
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] != ".":
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if self.get(x + dx, y + dy) not in (".", "V"):
                        add.append((x, y))
                        break
        for x, y in add:
            self.px[y][x] = "V"

    def rows(self) -> list[str]:
        return ["".join(r) for r in self.px]


def write(id_: str, rows: list[str], note: str) -> None:
    used = {c for r in rows for c in r}
    legend = {k: v for k, v in LEGEND.items() if k in used or k == "."}
    data = {"id": id_, "out": f"{OUT}/{id_}.png", "note": note, "legend": legend, "frames": [rows]}
    (SRC / f"{id_}.json").write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


# --- zębatki ------------------------------------------------------------------------------------------------------
# ramp: [cień, środek, światło, blik]
TONES = {
    "installed": ["f", "F", "b", "B"],
    "available": ["A", "a", "a", "f"],
    "locked": ["v", "A", "A", "A"],
}
TEETH = {32: 10, 40: 12, 48: 14, 60: 16}


def gear(c: Canvas, n: int, tone: str, ox: int = 0, oy: int = 0, spokes: int = 0) -> None:
    ramp = TONES[tone]
    cx = cy = (n - 1) / 2.0
    ro = n / 2.0 - 1.0
    rr = ro - 3.0
    teeth = TEETH[n]
    for y in range(n):
        for x in range(n):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            ang = (math.atan2(dy, dx) + math.pi) / (2 * math.pi)
            tooth = (ang * teeth) % 1.0 < 0.5
            if d > ro or (d > rr and not tooth):
                continue
            lit = (-dx - dy) / max(d, 0.001)  # światło z lewej-góry
            if d > rr - 1.0:
                col = ramp[2] if lit > 0.3 else (ramp[1] if lit > -0.4 else ramp[0])
                if tooth and lit > 0.75 and d > rr:
                    col = ramp[3]
            elif d > rr - 3.0:
                col = ramp[1] if lit > -0.2 else ramp[0]
            else:
                col = ramp[0] if (x + y) % 2 == 0 and lit < -0.5 else ramp[1]
            if spokes and rr - 3.0 >= d > n * 0.2:
                sa = (ang * spokes) % 1.0
                col = ramp[2] if sa < 0.18 else ("V" if sa > 0.82 or sa < 0.0 else "v")
            c.put(ox + x, oy + y, col)
    # piasta – ciemny pierścień oddziela zęby od płytki
    for y in range(n):
        for x in range(n):
            if abs(math.hypot(x - cx, y - cy) - (rr - 3.0)) < 0.5:
                c.put(ox + x, oy + y, "V" if tone != "installed" else "f")


# --- płytki -------------------------------------------------------------------------------------------------------
PLATES = {"normal": (24, 1), "notable": (30, 1), "keystone": (34, 2)}


def plate(kind: str, locked: bool) -> Canvas:
    size, bands = PLATES[kind]
    c = Canvas(size, size)
    c.rect(0, 0, size, size, "V")
    o = 1
    for b in range(bands):
        c.clear_rect(o, o, size - 2 * o, size - 2 * o)  # pas ramki rangi (maluje scena)
        o += 2
        if b < bands - 1:
            c.rect(o, o, size - 2 * o, size - 2 * o, "V")
            o += 1
    # wnęka okienka: górna/lewa krawędź cień `void`, dolna/prawa światło `panel`
    w = size - 2 * o
    c.rect(o, o, w, w, "A")
    c.rect(o, o, w, 1, "V")
    c.rect(o, o, 1, w, "V")
    inner = w - 2
    for j in range(inner):
        for i in range(inner):
            col = "v"
            if locked:
                col = "V" if (i + j) % 6 < 3 else "v"
            c.put(o + 1 + i, o + 1 + j, col)
    # nity w rogach pasa ramki (żelazo, blik `flesh-dark`)
    for (x, y) in ((1, 1), (size - 3, 1), (1, size - 3), (size - 3, size - 3)):
        c.put(x, y, "a")
        c.put(x + 1, y, "A")
        c.put(x, y + 1, "A")
        c.put(x + 1, y + 1, "V")
        c.put(x, y, "f" if not locked else "A")
    return c


# --- napęd --------------------------------------------------------------------------------------------------------
HOURGLASS = [
    "VVVVVVVVVV",
    "VbbbbbbbbV",
    ".VBFFFFbV.",
    "..VBFFbV..",
    "...VBbV...",
    "...VFbV...",
    "..VbFFbV..",
    ".VbFFFFFV.",
    "VbbbbbbbbV",
    "VVVVVVVVVV",
]


def hub() -> Canvas:
    c = Canvas(60, 60)
    gear(c, 60, "installed", spokes=6)
    # środek: tarcza `void` z klepsydrą
    for y in range(60):
        for x in range(60):
            d = math.hypot(x - 29.5, y - 29.5)
            if d <= 10.5:
                c.put(x, y, "v" if d > 9.5 else "V")
    c.stamp(HOURGLASS, 25, 25)
    c.outline()
    return c


# --- nowe ikony 16×16 (bez obrysu – dodaje outline) ---------------------------------------------------------------
ICONS = {
    # SURVIVOR % – aureola nad zakapturzoną głową (ocalony; zieleń tylko jako blik łaski)
    "aureola": [
        "................",
        "....BBBBBBBB....",
        "...Bb......bB...",
        "....bbbbbbbb....",
        "................",
        "......ffff......",
        ".....fFFFFf.....",
        "....fFbbbbFf....",
        "....fFbVVbFf....",
        "....fFbbbbFf....",
        "....ffFbbFff....",
        "...ffffFFffff...",
        "..fFFFFFFFFFFf..",
        "..fFFFFFFFFFFf..",
        "..ffffffffffff..",
        "................",
    ],
    # SOULS – aureola nad monetą duszy
    "aureola_moneta": [
        "................",
        "...BBBBBBBBBB...",
        "..Bb........bB..",
        "...bbbbbbbbbb...",
        "................",
        ".....bbbbbb.....",
        "....bBBBBBBb....",
        "...bBBbbbbBBb...",
        "...bBbFFFFbBb...",
        "...bBbFbbFbBb...",
        "...bBbFFFFbBb...",
        "...bBBbbbbBBf...",
        "....bBBBBBBf....",
        ".....ffffff.....",
        "................",
        "................",
    ],
    # ALEMBIC TIME – kocioł na nóżkach, opar łaski (gaz = zieleń dozwolona)
    "kociol": [
        "......g..g......",
        ".......gG.......",
        "......Gg........",
        "................",
        "..aaaaaaaaaaaa..",
        "..AaaaaaaaaaaA..",
        "..AAGGGGGGGGAA..",
        "..AaggggggggaA..",
        "..AaAAAAAAAAaA..",
        "..AaAAAAAAAAaA..",
        "...AaAAAAAAaA...",
        "....AAAAAAAA....",
        "....A.FFFF.A....",
        "...AA.rRRr.AA...",
        "......DDDD......",
        "................",
    ],
    # CRUCIBLE – tygiel z kryształem (CRYSTAL FIND)
    "crucible": [
        "................",
        "......BbF.......",
        ".....BbbFf......",
        "....BbbFFff.....",
        ".....bFFff......",
        "......Ff........",
        "..aaaaaaaaaaaa..",
        "..aAAAAAAAAAAA..",
        "...aFFFFFFFFA...",
        "...aAAAAAAAAA...",
        "....aAAAAAAA....",
        "....aAAAAAAA....",
        ".....aAAAAA.....",
        "......AAAA......",
        "....DDDDDDDD....",
        "................",
    ],
    # KILL CAP (BUTCHER'S TALLY) – deska rzeźnika z nacięciami, kropla krwi przy ostatnim
    "tally": [
        "................",
        "................",
        "..ffffffffffff..",
        "..fFFFFFFFFFFD..",
        "..fFBFBFBFBFFD..",
        "..fFBFBFBFBFFD..",
        "..fFBFBFBFBFFD..",
        "..fFBFBFBFBFFD..",
        "..fFBBBBBBBFFD..",
        "..fFBFBFBFBFFD..",
        "..fFFFFFFFFFFD..",
        "..DDDDDDDDDDDD..",
        "...........r....",
        "...........r....",
        "..........rr....",
        "................",
    ],
    # RANSOM CAP (RANSOM CHAIN) – ogniwa łańcucha z monetą okupu
    "ransom": [
        "................",
        "..aa............",
        ".a..a...........",
        ".a..a...........",
        "..aa............",
        "...aa...........",
        "..a..a..........",
        "..a..a..bbbbb...",
        "...aa..bBBBBBb..",
        "....aa.bBFFFBb..",
        "...a..abBFbFBf..",
        "...a..abBFFFBf..",
        "....aa.bBBBBBf..",
        "........fffff...",
        "................",
        "................",
    ],
    # napęd – klepsydra w zębatce (ikona węzła centralnego w panelu)
    "hub": [
        "......FFFF......",
        "...F.FbbbbF.F...",
        "..FFFb....bFFF..",
        "...Fb.VVVV.bF...",
        "..Fb.VBbbBV.bF..",
        ".Fb..VVBBVV..bF.",
        ".Fb...VbFV...bF.",
        "FFb....VV....bFF",
        "FFb...VbFV...bFF",
        ".Fb..VbFFbV..bF.",
        ".Fb.VbFFFFbV.bF.",
        "..Fb.VVVVVV.bF..",
        "...Fb......bF...",
        "..FFFb....bFFF..",
        "...F.FffffF.F...",
        "......FFFF......",
    ],
}


def main() -> None:
    ids = []
    for n, kind in ((32, "normal"), (40, "notable"), (48, "keystone")):
        for tone in TONES:
            c = Canvas(n, n)
            gear(c, n, tone)
            c.outline()
            id_ = f"cog_gear_{kind}_{tone}"
            write(id_, c.rows(), f"M10: zębatka {n}×{n} za płytką węzła {kind} – {tone} (placeholder; obrót = taśmy "
                  "Animatora _spin/_spin_rev)")
            ids.append(id_)
        for locked in (False, True):
            id_ = f"cog_plate_{kind}" + ("_locked" if locked else "")
            write(id_, plate(kind, locked).rows(), f"M10: płytka węzła {kind}; pas ramki rangi przezroczysty – kolor "
                  "rangi maluje GearNode (placeholder)")
            ids.append(id_)
    write("cog_hub", hub().rows(), "M10: napęd drzewka 60×60 – zębatka flesh ze szprychami i klepsydrą (placeholder)")
    ids.append("cog_hub")
    for slug, rows in ICONS.items():
        c = Canvas(16, 16)
        c.stamp(rows, 0, 0)
        c.outline()
        id_ = f"icon_cog_{slug}"
        write(id_, c.rows(), f"M10: ikona premii {slug} 16×16 – brak w machine-hd-icons.png (placeholder)")
        ids.append(id_)
    print("\n".join(ids))


if __name__ == "__main__":
    main()
