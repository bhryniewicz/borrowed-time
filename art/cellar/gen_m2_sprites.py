"""Grafiki statyczne M2 (Posadzka, Maszyny, Zsyp) → art/src/<id>.json → PNG (tools/art/grid_to_png.py).

Źródło wyglądu (D56): system designu `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`:
- Maszyny HD seria B: `Animations/machines_hd_b/<kod>Hd_strip.png` – klatka 0 = spoczynek (kopia w docs/grafika/assets/).
  Poprawki palety: (45,44,54) → wall-seam, (124,66,68) → flesh-dark, cień alfa 150 → void (dither już w siatce).
- Ofiary v3: `Characters/victim-*.png` (24×36) i poświata `-glow-1/2` (36×52).
- Posadzka / ściana / Zsyp / pierścień: makieta `views/ScreenCellar.html` (`drawFloor`, `drawWall`, `ring`, `drawChute`) –
  ten sam algorytm piksel w piksel; posadzka i ściana szersze o 3 px (pole gry w grze 1424×968, makieta 1416×960).
- Plamy: `GRIDS.stain1..3` w `components/bundle.js`.
Własne (DO NARYSOWANIA w 04_assety.md): 7 ikon grzechów, 6 znaków Ciężarów, przekreślone ikony waluty (⊘), ikony HUD
STREAK/KILLS, strzałka wyboru, obrys podświetlenia Maszyny, rozbryzg (klatka 0), nogi w rynnie.

Użycie: python3 art/cellar/gen_m2_sprites.py
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PALJ = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
LETTERS: dict = PALJ["letters"]
TOK2L = {v: k for k, v in LETTERS.items()}
RGB2L = {tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)): TOK2L[t] for t, h in PALJ["colors"].items()}
FIX = {(45, 44, 54): "W", (124, 66, 68): "f"}  # off-palette w taśmach systemu → najbliższy token
DS = ROOT / "docs/grafika/assets"

OUT: dict = {}  # id → (rows, folder, note)


def png_grid(path: Path, box=None) -> list:
    im = Image.open(path).convert("RGBA")
    if box:
        im = im.crop(box)
    rows = []
    for y in range(im.height):
        r = ""
        for x in range(im.width):
            p = im.getpixel((x, y))
            if p[3] == 0:
                r += "."
            elif p[3] < 255:
                r += "V"  # cień z ditheru (rgba(0,0,0,.55)) → void
            else:
                r += RGB2L.get(p[:3]) or FIX[p[:3]]
        rows.append(r)
    return rows


def add(sid: str, rows: list, folder: str, note: str) -> None:
    w = len(rows[0])
    assert all(len(r) == w for r in rows), (sid, [len(r) for r in rows])
    OUT[sid] = (rows, folder, note)


def sub(rows: list, repl: dict) -> list:
    """repl: {(x, y): litera} – podmiana pikseli."""
    g = [list(r) for r in rows]
    for (x, y), c in repl.items():
        g[y][x] = c
    return ["".join(r) for r in g]


# ---------------------------------------------------------------- Maszyny tier I (klatka 0 taśmy)
MACHINES = {"key_box": "keyBoxHd", "sand_cage": "sandCageHd", "glass_path": "glassPathHd"}


def outline(rows: list) -> list:
    """Obrys podświetlenia 1 px `bone` wokół sylwetki (bez cienia z ditheru), siatka +1 px z każdej strony."""
    h, w = len(rows), len(rows[0])
    solid = [[False] * (w + 2) for _ in range(h + 2)]
    for y in range(h):
        for x in range(w):
            # sylwetka = piksele kryjące poza dolnym cieniem (wiersze ≥ 46 to cień ditheru)
            solid[y + 1][x + 1] = rows[y][x] != "." and y < 46
    g = []
    for y in range(h + 2):
        r = ""
        for x in range(w + 2):
            if solid[y][x]:
                r += "."
                continue
            near = any(0 <= y + dy < h + 2 and 0 <= x + dx < w + 2 and solid[y + dy][x + dx]
                       for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)))
            r += "B" if near else "."
        g.append(r)
    return g


for mid, code in MACHINES.items():
    rows = png_grid(DS / f"Animations/machines_hd_b/{code}_strip.png", (0, 0, 48, 48))
    add(f"machine_{mid}", rows, "machines",
        f"system designu: Animations/machines_hd_b/{code}_strip.png klatka 0 (spoczynek), 48×48 ×2")
    # plama krwi na kamiennej płycie (wiersze 39–40) → wariant bez krwi
    red = {(x, y): "a" for y in (39, 40) for x in range(48) if rows[y][x] in "rD"}
    add(f"machine_{mid}_reduced", sub(rows, red), "machines",
        f"jak machine_{mid}, plama na płycie zamalowana ash-light (krew ograniczona)")
    add(f"machine_{mid}_outline", outline(rows), "machines",
        "obrys podświetlenia 1 px bone (50×50, przesunięcie −1,−1 względem Maszyny); ofiara zaznaczona → wolna Maszyna")

# ---------------------------------------------------------------- Ofiary v3
for w in ("light", "medium", "heavy", "innocent"):
    add(f"victim_{w}", png_grid(DS / f"Characters/victim-{w}.png"), "victims",
        f"system designu: Characters/victim-{w}.png (24×36 ×3)")
for k in (1, 2):
    add(f"victim_innocent_glow_{k}", png_grid(DS / f"Characters/victim-innocent-glow-{k}.png"), "victims",
        f"system designu: Characters/victim-innocent-glow-{k}.png (36×52 ×3, poświata 2 kl.)")

# ---------------------------------------------------------------- Plamy krwi (GRIDS.stain1..3)
STAINS = {
    1: ['..rr....', '.rRRr.r.', 'rRRRRr..', '.rRRRRr.', '..rRRr..', '....r..r'],
    2: ['r....r...', '.r..rr..r', '..rRRRr..', '.rRRRRRr.', 'rRRRDRRRr', '.rRRRRRr.', '..rRRRr.r', '.r..r....',
        'r......r.'],
    3: ['.DDDD.....', 'DrrrrD....', 'DrrrrrDDD.', '.DrrrrrrrD', '..DDDrrrD.', '.....DDD..'],
}
for k, g in STAINS.items():
    add(f"stain_{k}", g, "gore", f"system designu: GRIDS.stain{k} (BloodStain, ×3; brak w trybie ograniczonym)")

add("gore_splash", [
    "...r......r.",
    "r.....r.....",
    "..r.rRr..r..",
    "....rRRr....",
    ".r.rRRRRr.r.",
    "...rRRRRr...",
    "r..rRRRr..r.",
    "....rrr.....",
    ".r.......r..",
    "....r..r....",
], "gore", "rozbryzg przy hit_frame – klatka 0 (animacja: Animator); tylko blood_mode full")

# ---------------------------------------------------------------- Posadzka / ściana / Zsyp / pierścień (makieta)
COL = {"V": "V", "v": "v", "w": "W", "A": "A", "a": "a", "F": "F", "f": "f", "r": "r", "D": "D", "R": "R"}


def i32(n: int) -> int:
    n &= 0xFFFFFFFF
    return n - (1 << 32) if n & 0x80000000 else n


def hsh(x: int, y: int) -> int:
    return (i32(x * 73856093) ^ i32(y * 19349663)) & 0xFFFFFFFF


def floor(w: int, h: int, reduced: bool) -> list:
    g = [["v"] * w for _ in range(h)]
    drains = [("u", 300), ("u", 760), ("v", -160)]
    for y in range(h):
        for x in range(w):
            u, v = x + 2 * y, x - 2 * y
            tu, tv = u % 32, v % 32
            c = "v"
            if (u // 32 + v // 32) % 2 == 0:
                c = "w"
            if tu == 0 or tv == 0:
                c = "V"
            else:
                hs = hsh(x, y)
                if hs % 53 == 0:
                    c = "A"
                elif hs % 97 == 0:
                    c = "f"
            for kind, d in drains:
                k = (u if kind == "u" else v) - d
                ak = abs(k)
                if ak <= 7:
                    c = "V" if ak >= 6 else "a" if ak == 5 else "A"
                    if ak <= 1:
                        c = "V"
                        seg = (v if kind == "u" else u) % 40
                        if seg < 12 and not reduced:
                            c = "r" if seg < 4 else "D"
            g[y][x] = c
    for px, py in ((176, 62), (296, 232)):  # kratki odpływu
        for yy in range(-6, 7):
            for xx in range(-10, 11):
                e = abs(xx) / 10 + abs(yy) / 6
                if e <= 1 and 0 <= px + xx < w and 0 <= py + yy < h:
                    g[py + yy][px + xx] = "a" if e > 0.85 else ("V" if xx % 3 == 0 else "A")
    return ["".join(COL[c] for c in r) for r in g]


def wall(w: int, h: int, reduced: bool) -> list:
    g = [["A"] * w for _ in range(h)]
    for y in range(h - 6):
        row, ry = y // 7, y % 7
        off = 0 if row % 2 else 11
        for x in range(w):
            bx = (x + off) % 22
            if ry == 6 or bx == 21:
                g[y][x] = "w"
            elif ry == 0:
                g[y][x] = "a"
            else:
                hs = hsh(x, y)
                if hs % 41 == 0:
                    g[y][x] = "w"
                elif hs % 113 == 0:
                    g[y][x] = "f"
    for x in range(w):  # listwa i cień przy posadzce
        g[h - 6][x] = g[h - 5][x] = "a"
        g[h - 4][x] = g[h - 3][x] = "v"
        g[h - 2][x] = g[h - 1][x] = "V"
    if not reduced:  # zacieki krwi
        for dx, dy, dl in ((60, 30, 14), (205, 20, 22), (330, 26, 16), (430, 14, 30)):
            for yy in range(dy, dy + dl):
                g[yy][dx] = "D"
            for yy in range(dy + dl - 3, dy + dl):
                g[yy][dx] = "r"
    return ["".join(COL[c] for c in r) for r in g]


def canvas(w, h):
    return [["."] * w for _ in range(h)]


def rect(g, x, y, ww, hh, c):
    for yy in range(y, y + hh):
        for xx in range(x, x + ww):
            if 0 <= yy < len(g) and 0 <= xx < len(g[0]):
                g[yy][xx] = c


def ring(locked: bool) -> list:
    """Pierścień w ścianie (makieta ring()): mocowanie 7×6 + kółko r 3.2–5.4; puste mocowanie: tylko 7×6."""
    if locked:
        g = canvas(7, 6)
        x0, y0 = 0, 0
    else:
        g = canvas(11, 17)
        x0, y0 = 2, 0
    rect(g, x0, y0, 7, 6, "V")
    rect(g, x0 + 1, y0 + 1, 5, 4, "v" if locked else "a")
    g[y0 + 2][x0 + 3] = "V"
    g[y0 + 1][x0 + 1] = "w" if locked else "F"
    if not locked:
        cx, cy = x0 + 3, y0 + 11
        for yy in range(-5, 6):
            for xx in range(-5, 6):
                d = (xx * xx + yy * yy) ** 0.5
                if 3.2 <= d <= 5.4:
                    g[cy + yy][cx + xx] = "V" if (d > 4.6 or d < 3.6) else ("F" if yy < 0 else "a")
        g[y0 + 5][cx] = "V"
        g[y0 + 6][cx] = "a"
    return ["".join(COL.get(c, c) for c in r) for r in g]


def chute(reduced: bool) -> list:
    g = canvas(52, 50)
    rect(g, 2, 0, 48, 40, "V"); rect(g, 3, 1, 46, 38, "a"); rect(g, 3, 1, 46, 2, "F"); rect(g, 4, 3, 44, 1, "f")
    rect(g, 9, 7, 34, 33, "V")
    rect(g, 10, 8, 32, 32, "V")
    for y in range(20, 40):
        c = "v" if y < 26 else "A" if y < 32 else "a"
        x0 = 10 + max(0, (40 - y) // 5)
        rect(g, x0, y, 42 - x0 - (x0 - 10), 1, "V" if y % 3 == 0 else c)
    for y2 in range(21, 40, 6):
        g[y2][14] = "f"; g[y2][37] = "f"
    for px, py in ((5, 5), (46, 5), (5, 36), (46, 36), (5, 20), (46, 20)):
        g[py][px] = "f"; g[py][px + 1] = "V"; g[py + 1][px] = "V"
    rect(g, 4, 40, 44, 3, "V"); rect(g, 5, 40, 42, 2, "F"); rect(g, 6, 43, 40, 5, "V"); rect(g, 7, 43, 38, 4, "a")
    rect(g, 7, 43, 38, 1, "F")
    if not reduced:
        rect(g, 18, 41, 6, 2, "r"); rect(g, 19, 43, 3, 3, "D"); rect(g, 32, 41, 3, 2, "D"); g[46][20] = "r"
    for x2 in range(6, 46, 2):
        g[49][x2] = "V"
    return ["".join(COL.get(c, c) for c in r) for r in g]


def chute_legs() -> list:
    """Nogi czekającego w rynnie (makieta: Q.full) – nakładka 52×50 na Zsyp, tylko gdy rynna niepusta."""
    g = canvas(52, 50)
    rect(g, 22, 12, 3, 8, "f"); rect(g, 28, 12, 3, 7, "f"); rect(g, 22, 12, 3, 1, "V")
    return ["".join(r) for r in g]


FW, FH = 475, 323  # 1425×969 ≥ pole gry 1424×968
add("cellar_floor", floor(FW, FH, False), "cellar", "makieta drawFloor (kafle 3/4, rynny z krwią), ×3")
add("cellar_floor_reduced", floor(FW, FH, True), "cellar", "jak cellar_floor, rynny bez krwi")
add("cellar_wall", wall(FW, 60, False), "cellar", "makieta drawWall bez pierścieni (cegły, listwa, zacieki), ×3")
add("cellar_wall_reduced", wall(FW, 60, True), "cellar", "jak cellar_wall, bez zacieków krwi")
add("cellar_ring", ring(False), "cellar", "makieta ring(): pierścień z mocowaniem 11×17, ×3")
add("cellar_ring_mount", ring(True), "cellar", "makieta ring(locked): puste mocowanie 7×6 (RING 40/80/160/320 – disabled do M7)")
add("cellar_chute", chute(False), "cellar", "makieta drawChute: okap, otwór, zjeżdżalnia, blacha z krwią, 52×50 ×3")
add("cellar_chute_reduced", chute(True), "cellar", "jak cellar_chute, blacha bez krwi")
add("cellar_chute_legs", chute_legs(), "cellar", "nogi w rynnie przy pełnej posadzce (nakładka na Zsyp)")

# ---------------------------------------------------------------- Ikony grzechów 16×16 (×2–×3)
SINS = {
    "greed": [  # sakiewka z monetą
        "................",
        "......VVVV......",
        ".....VFffDV.....",
        "......VffV......",
        ".....VDDDDV.....",
        "....VFFfffDV....",
        "...VFbFfffffV...",
        "..VFbFFffffffV..",
        "..VFFFVVVVfffV..",
        "..VFFVbBBbVffV..",
        "..VFFVBbbfVffV..",
        "..VFFVbbffVfDV..",
        "..VfFFVVVVffDV..",
        "...VffffffDDV...",
        "....VVVVVVVV....",
        "................",
    ],
    "wrath": [  # płomień
        "................",
        "......V.........",
        ".....VrV........",
        ".....VrrV...V...",
        "....VrrrV..VrV..",
        "....VrrrrV.VrV..",
        "...VrrFrrrVrrV..",
        "...VrrFFrrrrrV..",
        "..VDrFbFFrrrrDV.",
        "..VDrFbbFFrrrDV.",
        "..VDrFbBbFFrrDV.",
        "..VDrrFbbbFrrDV.",
        "...VDrrFFFrrDV..",
        "....VDDrrrDDV...",
        ".....VVVVVVV....",
        "................",
    ],
    "sloth": [  # ślimak
        "................",
        "................",
        "......VVVVV.....",
        ".....VFFFFfV....",
        "....VFbVVVFfV...",
        "....VFVffVVfV...",
        "....VFVfVFVfV...",
        "....VFVVFfVfV...",
        "....VfFFFfVfV...",
        ".V.V.VffffDV....",
        "VbVbVVVVVVVVVV..",
        "VbbbbbbbbbbbbbV.",
        ".VbbbbbbbbbbbbfV",
        "..VVVVVVVVVVVVV.",
        "................",
        "................",
    ],
    "pride": [  # korona
        "................",
        "................",
        "..V....VV....V..",
        ".VBV..VBBV..VBV.",
        ".VbV..VbbV..VbV.",
        ".VbFV.VbbV.VFfV.",
        ".VbFFVBbbFVFFfV.",
        ".VbFFFFbbFFFFfV.",
        ".VBFFFFFFFFFFfV.",
        ".VbrFFFrrFFFrfV.",
        ".VbFFFFFFFFFFfV.",
        ".VBBBBBBBBBBbbV.",
        ".VbbbbbbbbbbbfV.",
        "..VVVVVVVVVVVV..",
        "................",
        "................",
    ],
    "envy": [  # oko
        "................",
        "................",
        "................",
        ".....VVVVVV.....",
        "...VVBBBBBbVV...",
        "..VBBBVVVVbbbV..",
        ".VBBBVffffVbbbV.",
        "VBBBVfVVBffVbbbV",
        "VBBBVfVVVffVbbfV",
        ".VBbVffffffVbfV.",
        "..VbbVffffVbfV..",
        "...VVbVVVVfVV...",
        ".....VVVVVV.....",
        "................",
        "................",
        "................",
    ],
    "gluttony": [  # udziec
        "................",
        "................",
        ".....VVVVV......",
        "...VVfFFFfVV....",
        "..VfFFbFFFffV...",
        "..VFFbFFFFffV...",
        ".VfFFFFFFFffDV..",
        ".VfFFFFFFffDDV..",
        ".VffFFFFffDDV...",
        "..VfffffDDDV....",
        "...VDDDDVBV.....",
        "....VVVVBBV.....",
        "........VBBVVV..",
        ".......VBBBBBbV.",
        "........VVVVbV..",
        "............V...",
    ],
    "lust": [  # serce
        "................",
        "................",
        "..VVVV...VVVV...",
        ".VrBrrV.VrrrDV..",
        "VrBrrrrVrrrrrDV.",
        "VrBrrrrrrrrrrDV.",
        "VrrrrrrrrrrrrDV.",
        "VrrrrrrrrrrrDDV.",
        ".VrrrrrrrrrDDV..",
        "..VrrrrrrrDDV...",
        "...VrrrrrDDV....",
        "....VrrrDDV.....",
        ".....VrDDV......",
        "......VDV.......",
        ".......V........",
        "................",
    ],
}
for k, g in SINS.items():
    add(f"icon_sin_{k}", g, "ui", f"ikona grzechu {k.upper()} 16×16 (plakietka grzechu, tag Maszyny; ×2–×3)")


# ---------------------------------------------------------------- Znaki Ciężarów 16×16 (odważniki żelazne)
def weight_icon(n: int) -> list:
    """n odważników (1–3) obok siebie / w stosie; żelazo void → void-2 → panel → ash-light, blik flesh-dark."""
    g = canvas(16, 16)
    spots = {1: [(4, 6)], 2: [(1, 6), (8, 6)], 3: [(1, 8), (8, 8), (4, 1)]}[n]
    for ox, oy in spots:
        # uchwyt
        rect(g, ox + 2, oy, 4, 3, "V"); rect(g, ox + 3, oy + 1, 2, 1, ".")
        # korpus trapez 8×6
        for i, (a, b) in enumerate(((1, 7), (1, 7), (0, 8), (0, 8), (0, 8), (0, 8))):
            y = oy + 2 + i
            for x in range(a, b):
                edge = x == a or x == b - 1 or i == 5 or i == 0
                g[y][ox + x] = "V" if edge else ("a" if x == a + 1 else "A" if x < b - 2 else "v")
        g[oy + 3][ox + 2] = "f"
    return ["".join(r) for r in g]


add("icon_weight_light", weight_icon(1), "ui", "Ciężar LIGHT – 1 odważnik (16×16)")
add("icon_weight_medium", weight_icon(2), "ui", "Ciężar MEDIUM – 2 odważniki")
add("icon_weight_heavy", weight_icon(3), "ui", "Ciężar HEAVY – 3 odważniki")
add("icon_weight_contrite", [  # łza – tylko Dusze
    "................",
    ".......VV.......",
    "......VBbV......",
    "......VBbV......",
    ".....VBBbbV.....",
    ".....VBbbbV.....",
    "....VBBbbbfV....",
    "....VBbbbbfV....",
    "...VBBbbbbbfV...",
    "...VBbbbbbbfV...",
    "...VbbbbbbffV...",
    "....VbbbbffV....",
    ".....VffffV.....",
    "......VVVV......",
    "................",
    "................",
], "ui", "Ciężar CONTRITE (Skruszony, tylko Dusze) – łza bone-shade")
add("icon_weight_hardened", [  # kamienne serce w łańcuchu – tylko Krew
    "................",
    "..VVVV...VVVV...",
    ".VaaAAV.VaAAvV..",
    "VaaAAAAVaAAAAvV.",
    "VaAAvAAAAAvAAvV.",
    "VaAAAvAAAvAAAvV.",
    "VaAAAAAvAAAAvvV.",
    ".VaAAAAvAAAAvV..",
    "..VaAAvAAAAvV...",
    "...VaAvAAAvV....",
    "....VAAvAvV.....",
    ".....VAvvV......",
    "......VvV.......",
    ".......V........",
    "................",
    "................",
], "ui", "Ciężar HARDENED (Zatwardziały, tylko Krew) – serce z kamienia z pęknięciem")
add("icon_weight_innocent", [  # aureola nad głową
    "................",
    "...VVVVVVVVVV...",
    "..VBBBBBBBBbbV..",
    "..VbVVVVVVVVfV..",
    "...VVV....VVV...",
    "................",
    ".....VVVVVV.....",
    "....VFFFFFfV....",
    "....VFbFFFfV....",
    "....VFVFFVfV....",
    "....VFFFFFfV....",
    ".....VfFFfV.....",
    "....VVVVVVVV....",
    "...VbbbbbbbbV...",
    "...VbBbbbbbfV...",
    "...VVVVVVVVVV...",
], "ui", "Ciężar INNOCENT (Niewinny) – aureola bone nad głową")


# ---------------------------------------------------------------- Waluta przekreślona (⊘) – plakietka wyceny
def crossed(src_id: str) -> list:
    d = json.loads((ROOT / f"art/src/{src_id}.json").read_text(encoding="utf-8"))
    leg = {k: (TOK2L[v] if v else ".") for k, v in d["legend"].items()}
    rows = ["".join(leg[c] for c in r) for r in d["frames"][0]]
    h, w = len(rows), len(rows[0])
    dim = {"R": "A", "r": "v", "B": "a"}  # przygaszona ikona: żelazo zamiast krwi
    g = [[dim.get(c, c) for c in r] for r in rows]
    for y in range(h):  # skos z prawej-góry do lewej-dołu, flesh-dark
        x = round((w - 1) - y * (w - 1) / (h - 1))
        g[y][x] = "f"
    return ["".join(r) for r in g]


add("icon_blood_none", crossed("icon_blood"), "ui", "Krew przekreślona (⊘): ofiara nie da Krwi – plakietka `20 ⊘`, łup `+0`")
add("icon_soul_none", crossed("icon_soul"), "ui", "Dusza przekreślona (⊘): ofiara nie da Dusz")

# ---------------------------------------------------------------- HUD M2
add("icon_kill", [  # czaszka
    "..VVVVVV..",
    ".VBBBBBbV.",
    "VBBBBBBbbV",
    "VBVVBBVVbV",
    "VBVVBBVVbV",
    "VBBBVVBbbV",
    ".VbBBBBbV.",
    "..VbVbVV..",
    "..VVVVVV..",
    "..........",
], "ui", "KILLS – czaszka 10×10 (×2–×3)")
add("icon_streak", [  # trzy rosnące słupki krwi (jak .cl-streaks)
    "......VVV.",
    "......VRV.",
    "...VVVVrV.",
    "...VRVVrV.",
    "VVVVrVVrV.",
    "VRVVrVVrV.",
    "VrVVrVVrV.",
    "VrVVrVVrV.",
    "VDVVDVVDV.",
    "VVVVVVVVV.",
], "ui", "STREAK – trzy rosnące słupki blood (Passa), 10×10")
add("icon_select_arrow", [  # strzałka nad zaznaczoną ofiarą (SelectArrow obrócona w dół)
    "VVVVVVVVV",
    "VBBBBBBbV",
    ".VBBBBbV.",
    "..VBBbV..",
    "...VbV...",
    "....V....",
], "ui", "strzałka wyboru nad zaznaczoną ofiarą (SelectArrow, bone), 9×6 ×3")
add("icon_pull_tail", [  # ogon dymka PULL! (bone, krawędź ink)
    "KBBBBBBK",
    ".KBBBBK.",
    "..KBBK..",
    "...KK...",
], "ui", "ogon dymka PULL! / 50% (×3 → 24×12), pod 9p_pull")


def main() -> int:
    srcs = []
    for sid, (rows, folder, note) in OUT.items():
        used = sorted({c for r in rows for c in r} - {"."})
        legend = {".": None}
        legend.update({c: LETTERS[c] for c in used})
        src = {"id": sid, "out": f"assets/sprites/{folder}/{sid}.png", "note": note + " (M2, placeholder)",
               "legend": legend, "frames": [rows]}
        p = ROOT / f"art/src/{sid}.json"
        p.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        srcs.append(p)
    for p in srcs:
        r = subprocess.run([sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(p), "--preview", "8"],
                           capture_output=True, text=True)
        if r.returncode:
            print(p.name, r.stdout, r.stderr, file=sys.stderr)
            return 1
    print(f"M2: {len(srcs)} sprite'ów")
    return 0


if __name__ == "__main__":
    sys.exit(main())
