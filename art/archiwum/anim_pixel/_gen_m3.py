"""Generator animacji M3 (Koniec życia, Drzewo Blizn) → art/anim/<rzecz>/<id>.json. Q-055.

Uruchom: python3 art/anim/_gen_m3.py, potem python3 tools/art/anim.py build art/anim/hourglass_rain/*.json
art/anim/scar_tree/*.json. Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie.

Źródła (D56 – system designu = źródło prawdy o wyglądzie; sprite'y Grafika z art/scar_tree/gen_scar_tree.py):
- hourglass_rain/tumble_<rozmiar>_<warstwa> – 6 klepsydr deszczu (assets/sprites/life_summary/hourglass_rain_*.png).
  Kadr kwadratowy (duże 18×18, małe 10×10), klatka 0 = PNG Grafika (dopełniony przezroczystością), klatki 1–3 =
  obrót SIATKI o 90° w prawo (jak rot() w makiecie ScreenLifeSummary) – w scenie nic się nie obraca. 12 fps, pętla;
  tempo jak w makiecie (co 10/7/5 kroków far/mid/near) → 4/3/2 tiki na ćwierć obrotu (ROBOCZE).
- scar_tree/carve – ostrze prowadzące cięcie na końcu rany (11×11, środek = czubek; w makiecie zapowiedziane „w grze dojdzie ostrze”)
  + TABELA CZASÓW wyrycia: 10 klatek = 10 skoków ScarLine.progress (klatka i → progress (i+1)/10), 40 fps,
  durations 4,3,2,2,2,2,1,1,1,2 = 20 tików = 0,5 s (ostrze wgryza się wolniej, potem tnie szybciej, oparcie na końcu).
  hit_frame 9 = rana doszła do węzła → start carve_flash. Bez krwi (rdzeń `blood` rysuje ScarLine – przy krwi
  ograniczonej scena go pomija), więc bez _reduced.
- scar_tree/carve_flash_<kształt> – błysk węzła po wyryciu, nakładka 56×56 na komórkę node_shapes (środek 27,27):
  0 = obwódka `bone` r+2 (= kolumna `flash` atlasu, edgeShape z makiety), 1 = obwódka rozchodzi się do r+3,
  2 = r+3 ditherem 50% (zanik bez alfy). 12 fps, durations 4,3,2 (0,75 s ≈ 0,7 s makiety), hit_frame 0.
  Kształty jak w node_shapes.json: disc12 (perk), disc14 (korzeń), oct14 (III), oct16 (capstone), oct19 (Pakt),
  diamond17 (zbieg).
- scar_tree/scar_pop – „+1 Blizna” przy źródle: icon_scar (art/src/icon_scar.json, 10×9) w kadrze 10×12:
  0 = ikona na dole (spoczynek), 1–2 skok o 2 i 3 px, 3 = mniejsza ikona 6×6 na szczycie (zanik podmianą, bez alfy).
  12 fps, durations 2,1,3,2.
- scar_tree/seam_burst (+ _reduced) – reset: szew pęka w punkcie rany (nakładka 15×15, środek 7,7), 6 kl. · 12 fps:
  0 = napięty węzeł szwu, 1 = pęknięcie (hit), 2–3 nitki odskakują, kropla krwi, 4 = strzępy ditherem, 5 = pusto.
  _reduced = te same klatki bez `blood`/`alarm`.
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LETTERS = {"V": "void", "v": "void-2", "A": "panel", "w": "wall-seam", "p": "pause-stripe", "a": "ash-light",
           "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood",
           "D": "scab", "G": "grace", "g": "grace-dark", "K": "ink"}
_TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "docs/grafika/tokens.json").read_text())["color"]["tokens"]}
RGB = {tuple(int(_TOK[n][i:i + 2], 16) for i in (1, 3, 5)): c for c, n in LETTERS.items() if _TOK[n].startswith("#")}


def write(character, anim, frames, fps, loop, durations, title, note, hit=None, gore="none", scale=None):
    src = {"id": f"{character}_{anim}", "character": character, "animation": anim,
           "out": f"assets/anim/{character}/{character}_{anim}.png", "fps": fps, "loop": loop,
           "durations": durations, "gore": gore}
    if hit is not None:
        src["hit_frame"] = hit
    if scale:
        src["preview_scale"] = scale
    src.update({"title": title, "note": note, "frames": frames})
    d = HERE / character
    d.mkdir(exist_ok=True)
    (d / f"{src['id']}.json").write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def grid(w, h):
    return [["."] * w for _ in range(h)]


def rows(g):
    return ["".join(r) for r in g]


# ---------------------------------------------------------------- klepsydry deszczu

def png_grid(path):
    im = Image.open(ROOT / path).convert("RGBA")
    w, h = im.size
    px = im.load()
    return [[RGB[px[x, y][:3]] if px[x, y][3] else "." for x in range(w)] for y in range(h)]


def pad_square(g, n):
    h, w = len(g), len(g[0])
    oy, ox = (n - h) // 2, (n - w) // 2
    out = grid(n, n)
    for y in range(h):
        for x in range(w):
            out[oy + y][ox + x] = g[y][x]
    return out


def rot_cw(g):
    n = len(g)
    return [[g[n - 1 - x][y] for x in range(n)] for y in range(n)]


def tumble():
    ticks = {"far": 4, "mid": 3, "near": 2}
    for size, n in (("big", 18), ("small", 10)):
        for layer in ("far", "mid", "near"):
            g = pad_square(png_grid(f"assets/sprites/life_summary/hourglass_rain_{size}_{layer}.png"), n)
            fr = [g]
            for _ in range(3):
                fr.append(rot_cw(fr[-1]))
            t = ticks[layer]
            write("hourglass_rain", f"tumble_{size}_{layer}", [rows(f) for f in fr], 12, True, [t] * 4,
                  f"Klepsydra deszczu {size}/{layer}",
                  f"Koziołkowanie skokami 90° (obrót siatki, nie bitmapy); {t} tiki na ćwierć obrotu "
                  f"(far/mid/near 4/3/2 – ROBOCZE). Klatka 0 = hourglass_rain_{size}_{layer}.png.", scale=8)


# ---------------------------------------------------------------- Drzewo Blizn

def inside(s, dx, dy, r):
    """inside() z makiety ScreenScarTree.html."""
    if s == "disc":
        return dx * dx + dy * dy <= r * r + r * 0.7
    if s == "diamond":
        return abs(dx) + abs(dy) <= r
    if s == "oct":
        return abs(dx) <= r and abs(dy) <= r and abs(dx) + abs(dy) <= r * 1.42
    return abs(dx) <= r and abs(dy) <= r


def edge(g, s, cx, cy, r, ch, dash=None):
    for y in range(-r - 1, r + 2):
        for x in range(-r - 1, r + 2):
            if not inside(s, x, y, r):
                continue
            if all(inside(s, x + a, y + b, r) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                continue
            if dash and not dash(x, y):
                continue
            g[cy + y][cx + x] = ch


def carve_flash():
    shapes = {"disc12": ("disc", 12), "disc14": ("disc", 14), "oct14": ("oct", 14), "oct16": ("oct", 16),
              "oct19": ("oct", 19), "diamond17": ("diamond", 17)}
    for name, (s, r) in shapes.items():
        f0, f1, f2 = grid(56, 56), grid(56, 56), grid(56, 56)
        edge(f0, s, 27, 27, r + 2, "B")
        edge(f1, s, 27, 27, r + 3, "B")
        edge(f1, s, 27, 27, r + 2, "b")
        edge(f2, s, 27, 27, r + 3, "b", lambda x, y: (x if abs(x) <= abs(y) else y) % 2 == 0)
        write("scar_tree", f"carve_flash_{name}", [rows(f0), rows(f1), rows(f2)], 12, False, [4, 3, 2],
              f"Błysk węzła ({name})",
              "Nakładka na komórkę node_shapes (56×56, środek 27,27): 0 = obwódka bone r+2 (kolumna flash), "
              "1 = rozchodzi się do r+3, 2 = zanik ditherem. Po ostatniej klatce scena ukrywa nakładkę.",
              hit=0, scale=4)


BLADE = [
    # 7×7 w kadrze 11×11 (przesunięcie 1,1), ostrze tnące w dół-prawo, czubek ≈ środek kadru (5,5); blik miga
    ["..V....", ".VBV...", "VBbBV..", ".VBbBV.", "..VBbV.", "...VV..", "......."],
    ["..V....", ".VbV...", "VBBbV..", ".VbBBV.", "..VbBV.", "...VV..", "......."],
]


def carve():
    frames = []
    for i in range(10):
        g = grid(11, 11)
        for y, r in enumerate(BLADE[i % 2]):
            for x, c in enumerate(r):
                if c != ".":
                    g[1 + y][1 + x] = c
        frames.append(rows(g))
    write("scar_tree", "carve", frames, 40, False, [4, 3, 2, 2, 2, 2, 1, 1, 1, 2],
          "Wyrycie – tabela czasów",
          "10 kroków dorastania rany: klatka i → ScarLine.progress = (i+1)/10; durations (tiki 1/40 s) = 0,5 s. "
          "Klatki = ostrze 11×11, środek kadru = czubek rany (blik miga). hit_frame 9 = rana doszła do węzła → carve_flash.",
          hit=9, scale=8)


SMALL_SCAR = ["...VV.", "..VRV.", "VBVRV.", ".VRVB.", "VRV.V.", "VV...."]


def scar_pop():
    icon = json.loads((ROOT / "art/src/icon_scar.json").read_text(encoding="utf-8"))["frames"][0]
    out = []
    for oy in (3, 1, 0):
        g = grid(10, 12)
        for y, r in enumerate(icon):
            for x, c in enumerate(r):
                if c != ".":
                    g[oy + y][x] = c
        out.append(rows(g))
    g = grid(10, 12)
    for y, r in enumerate(SMALL_SCAR):
        for x, c in enumerate(r):
            if c != ".":
                g[1 + y][2 + x] = c
    out.append(rows(g))
    write("scar_tree", "scar_pop", out, 12, False, [2, 1, 3, 2], "+1 Blizna",
          "icon_scar podskakuje o 3 px (0 → 2 → 3) i znika podmianą na mniejszą ikonę; potem scena usuwa węzeł. "
          "Kadr 10×12, ikona ×2 jak w HUD.", scale=8)


SEAM = [
    # 15×15, środek (7,7); b = nitka, r/R = krew
    ["...............", "...............", "...............", "...............", "...............",
     ".....V...V.....", "....VbV.VbV....", ".....VbVbV.....", "......VbV......", ".....VbVbV.....",
     "....VbV.VbV....", ".....V...V.....", "...............", "...............", "..............."],
    ["...............", "...............", "...............", "...............", "....V.....V....",
     "...VbV...VbV...", "....VbV.VbV....", ".....V.r.V.....", "......rRr......", ".....V.r.V.....",
     "....VbV.VbV....", "...VbV...VbV...", "....V.....V....", "...............", "..............."],
    ["...............", "...............", ".V.........V...", "VbV.......VbV..", ".VbV.....VbV...",
     "..V.......V....", "...............", "......rRr......", "......rrr......", ".......r.......",
     "..V.......V....", ".VbV.....VbV...", "VbV.......VbV..", ".V.........V...", "..............."],
    ["b..............", ".b..........b..", "..............b", "...............", "...............",
     "...............", "...............", "...............", "......rRr......", "......rrr......",
     ".......r.......", "...............", "b.............b", ".b...........b.", "..............."],
    ["...............", "b..............", "..............b", "...............", "...............",
     "...............", "...............", "...............", "...............", ".......r.......",
     "...............", ".......r.......", "...............", "b.............b", "..............."],
    ["..............."] * 15,
]


def seam_burst():
    note = ("Reset drzewa: szew pęka w punkcie wyrytej rany (nakładka 15×15, środek 7,7, kilka na linię), "
            "0 = napięty węzeł, 1 = pęknięcie (hit), 2–3 nitki odskakują, 4 = strzępy, 5 = pusto. ROBOCZE.")
    write("scar_tree", "seam_burst", SEAM, 12, False, [3, 1, 2, 2, 2, 1], "Pęknięcie szwu", note,
          hit=1, gore="full", scale=8)
    red = [[r.replace("r", ".").replace("R", ".") for r in f] for f in SEAM]
    write("scar_tree", "seam_burst_reduced", red, 12, False, [3, 1, 2, 2, 2, 1], "Pęknięcie szwu (krew ograniczona)",
          note + " Krew ograniczona: same nitki, bez kropli.", hit=1, gore="reduced", scale=8)


if __name__ == "__main__":
    tumble()
    carve_flash()
    carve()
    scar_pop()
    seam_burst()
    print("M3: 6 tumble, 6 carve_flash, carve, scar_pop, seam_burst(+_reduced)")
