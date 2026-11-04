"""Grafiki statyczne M5 (12 Maszyn, Stół kreślarski, ikony Serii/tierów, Q-093) → art/src/<id>.json → PNG.

Źródło wyglądu (D56): system designu `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K#readme`:
- Maszyny HD seria B: `Animations/machines_hd_b/<kod>Hd_strip.png` – klatka 0 = spoczynek (kopia w docs/grafika/assets/,
  po v126 już w palecie 17 tokenów – FIX zostaje na wypadek starszej kopii).
- Pergamin Stołu: makieta `views/ScreenSchematics.html` (`parchment()` – ten sam algorytm, rng mulberry32, seed 7/11/23/31/47).
Własne (DO NARYSOWANIA w 04_assety.md): rysunki tuszem 12 Maszyn (z sylwetki i jasności spoczynku), sylwetki znanych
Maszyn, ramki węzłów × stany, pieczęcie, kleks, karta oferty, ikony Serii/tierów, 5 ikon pomieszczeń, żetony Szału/Łaski.

Użycie: python3 art/machines/gen_m5_sprites.py
"""
from __future__ import annotations

import json
import math
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PALJ = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
LETTERS: dict = PALJ["letters"]
TOK2L = {v: k for k, v in LETTERS.items()}
RGB2L = {tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)): TOK2L[t] for t, h in PALJ["colors"].items()}
FIX = {(45, 44, 54): "W", (124, 66, 68): "f"}
DS = ROOT / "docs/grafika/assets"

OUT: dict = {}  # id → (rows, folder, note)

# id Maszyny w danych → (kod taśmy w systemie, art_id sprite'a)
MACHINES = {
    "sand_cage": ("sandCageHd", "machine_sand_cage"),
    "iron_maiden": ("ironMaidenHd", "machine_iron_maiden"),
    "acid_vat": ("acidVatHd", "machine_acid_vat"),
    "great_wheel": ("rackHd", "machine_rack"),
    "glass_walk": ("glassPathHd", "machine_glass_path"),
    "needle_chair": ("needleChairHd", "machine_needle_chair"),
    "cage_of_shame": ("gibbetHd", "machine_gibbet"),
    "breath_chamber": ("breathChamberHd", "machine_breath_chamber"),
    "key_chest": ("keyBoxHd", "machine_key_box"),
    "clock_collar": ("clockCollarHd", "machine_clock_collar"),
    "blood_jar": ("bloodJarHd", "machine_blood_jar"),
    "coil_of_fate": ("teslaCoilHd", "machine_tesla_coil"),
}
M2_DONE = {"sand_cage", "glass_walk", "key_chest"}  # spoczynek/_reduced/_outline z M2 (art/cellar/gen_m2_sprites.py)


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
                r += "V"
            else:
                r += RGB2L.get(p[:3]) or FIX[p[:3]]
        rows.append(r)
    return rows


def add(sid: str, rows: list, folder: str, note: str) -> None:
    w = len(rows[0])
    assert all(len(r) == w for r in rows), (sid, [len(r) for r in rows])
    OUT[sid] = (rows, folder, note)


def blank(w: int, h: int) -> list:
    return [["."] * w for _ in range(h)]


def rows_of(g: list) -> list:
    return ["".join(r) for r in g]


# ---------------------------------------------------------------- Maszyny: spoczynek, _reduced, _outline
def outline(rows: list) -> list:
    """Obrys podświetlenia 1 px `bone` wokół sylwetki (bez cienia z ditheru), siatka +1 px z każdej strony."""
    h, w = len(rows), len(rows[0])
    solid = [[False] * (w + 2) for _ in range(h + 2)]
    for y in range(h):
        for x in range(w):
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


def reduced(rows: list) -> list:
    """Krew ograniczona: plama na płycie (wiersze 38–40, `blood`/`scab`) → `ash-light` (jak M2); pozostała świeża krew
    (`blood`, np. rozbryzg na tarczy Obroży, krew w Słoju, fiolki Komory) → kolor sąsiadów bez krwi (większość)."""
    g = [list(r) for r in rows]
    h, w = len(g), len(g[0])
    for y in (38, 39, 40):
        for x in range(w):
            if g[y][x] in "rD" and 2 < x < w - 3:
                # plama na płycie: tylko piksele otoczone płytą (a/v) – nie drewno Maszyny nad płytą
                around = [g[y + dy][x + dx] for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)) if 0 <= y + dy < h]
                if y >= 39 or sum(c in "avrD" for c in around) >= 3:
                    g[y][x] = "a"
    for _ in range(4):
        todo = [(x, y) for y in range(h) for x in range(w) if g[y][x] in "rR"]
        if not todo:
            break
        for x, y in todo:
            cnt: dict = {}
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                if 0 <= y + dy < h and 0 <= x + dx < w:
                    c = g[y + dy][x + dx]
                    if c not in "rR.":
                        cnt[c] = cnt.get(c, 0) + 1
            if cnt:
                g[y][x] = max(sorted(cnt), key=lambda c: cnt[c])
    return rows_of(g)


IDLE: dict = {}
for mid, (code, art) in MACHINES.items():
    rows = png_grid(DS / f"Animations/machines_hd_b/{code}_strip.png", (0, 0, 48, 48))
    IDLE[mid] = rows
    if mid in M2_DONE:
        continue
    add(art, rows, "machines", f"system designu: Animations/machines_hd_b/{code}_strip.png klatka 0 (spoczynek), 48×48 ×2")
    add(f"{art}_reduced", reduced(rows), "machines",
        f"jak {art}: plama na płycie → ash-light, świeża krew → kolor sąsiadów (krew ograniczona)")
    add(f"{art}_outline", outline(rows), "machines",
        "obrys podświetlenia 1 px bone (50×50, przesunięcie −1,−1 względem Maszyny); ofiara zaznaczona → wolna Maszyna")


# ---------------------------------------------------------------- Stół kreślarski: rysunki tuszem i sylwetki (48×48)
LV = {"V": 0, "v": 0, "W": 0, "P": 0, "A": 1, "D": 1, "g": 1, "r": 1, "a": 2, "f": 2, "R": 2, "G": 3, "F": 3, "b": 4,
      "B": 4}


def plate_top(rows: list) -> int:
    """Pierwszy wiersz kamiennej płyty (obrys nad `..Vaaa`) – rysunek pomija płytę, zostaje linia podłoża."""
    return min(y for y, r in enumerate(rows) if r[2] == "V" and r[3] == "a" and y > 25) - 1


def ink(rows: list) -> list:
    """Rysunek tuszem na pergaminie: obrys i krawędzie brył `void`, cienie kreskowaniem 45° `flesh-dark`,
    jasne płaszczyzny puste (pergamin prześwituje); pod Maszyną kropkowana linia podłoża."""
    pt = plate_top(rows)

    def op(x: int, y: int) -> bool:
        return 0 <= x < 48 and 0 <= y < pt and rows[y][x] != "."

    out = []
    for y in range(48):
        r = ""
        for x in range(48):
            if y == pt:
                r += "V" if (1 <= x <= 46 and (x % 2 == 0 or op(x, y - 1))) else "."
                continue
            if not op(x, y):
                r += "."
                continue
            c = rows[y][x]
            if any(not op(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                r += "V"
                continue
            lv = LV[c]
            nb = [rows[y + dy][x + dx] for dx, dy in ((1, 0), (0, 1)) if op(x + dx, y + dy)]
            if any(abs(LV[n] - lv) >= 2 for n in nb):
                r += "V"
            elif lv == 0:
                r += "f" if (x - y) % 3 == 0 else "."
            elif lv == 1:
                r += "f" if (x - y) % 6 == 0 else "."
            else:
                r += "."
        out.append(r)
    return out


def silhouette(rows: list) -> list:
    pt = plate_top(rows)
    return ["".join("V" if (y < pt and c != ".") or (y == pt and 1 <= x <= 46) else "." for x, c in enumerate(r))
            for y, r in enumerate(rows)]


for mid, (code, _art) in MACHINES.items():
    add(f"schem_ink_{mid}", ink(IDLE[mid]), "schematics",
        f"rysunek tuszem {code} na pergaminie (węzeł Stołu, karta oferty), 48×48 ×3 (węzeł) / ×2 (karta)")
    add(f"silhouette_{mid}", silhouette(IDLE[mid]), "schematics",
        f"sylwetka {code} (Maszyna znana z poprzednich żyć, węzeł GOAL), 48×48 ×3")


# ---------------------------------------------------------------- pergamin (port parchment() z ScreenSchematics.html)
def mulberry(seed: int):
    s = [seed & 0xFFFFFFFF]

    def imul(a: int, b: int) -> int:
        return (a * b) & 0xFFFFFFFF

    def f() -> float:
        s[0] = (s[0] + 0x6D2B79F5) & 0xFFFFFFFF
        a = s[0]
        t = imul(a ^ (a >> 15), 1 | a)
        t = ((t + imul(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF) ^ t
        return ((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296

    return f


def jround(v: float) -> int:
    return math.floor(v + 0.5)


PX0, PY0, PX1, PY1 = 10, 34, 452, 354  # pergamin w siatce 640×360 (makieta)


def parchment(red: bool) -> list:
    r = mulberry(7)

    def edge(n: int, seed: int) -> list:
        rr = mulberry(seed)
        a = [rr() * 4 for _ in range(n)]
        for _ in range(2):
            for k in range(1, n - 1):
                a[k] = (a[k - 1] + a[k] + a[k + 1]) / 3
        for _ in range(4):
            c = math.floor(rr() * (n - 20)) + 10
            w = 3 + math.floor(rr() * 5)
            dd = 4 + math.floor(rr() * 4)
            for j in range(-w, w + 1):
                if 0 <= c + j < n:
                    a[c + j] = max(a[c + j], dd * (1 - abs(j) / (w + 1)))
        return [jround(v) for v in a]

    w, hh = PX1 - PX0 + 1, PY1 - PY0 + 1
    dt, db, dl, dr = edge(w, 11), edge(w, 23), edge(hh, 31), edge(hh, 47)

    def ed(x: int, y: int) -> int:
        return min(x - (PX0 + dl[y - PY0]), (PX1 - dr[y - PY0]) - x, y - (PY0 + dt[x - PX0]), (PY1 - db[x - PX0]) - y)

    g = blank(w + 2, hh + 2)  # +2: twardy cień `void` w prawo-dół (w makiecie `ink` – w grafice świata `void`)

    def put(x: int, y: int, c: str) -> None:
        gx, gy = x - PX0, y - PY0
        if 0 <= gx < w + 2 and 0 <= gy < hh + 2:
            g[gy][gx] = c

    for y in range(PY0, PY1 + 1):
        for x in range(PX0, PX1 + 1):
            if ed(x, y) >= 0:
                put(x + 2, y + 2, "V")
                put(x + 1, y + 2, "V")
    stains = [(150, 92, 20, "F"), (300, 270, 13, "F"), (437, 200, 9, "r"), (40, 150, 8, "F"), (330, 120, 6, "F")]
    for y in range(PY0, PY1 + 1):
        for x in range(PX0, PX1 + 1):
            e = ed(x, y)
            if e < 0:
                continue
            q = r()
            c = "b"
            if e == 0:
                c = "D" if q < 0.5 else "f"
            elif e == 1:
                c = "f" if q < 0.7 else "F"
            elif e <= 3:
                c = "F" if (x + y) % 2 == 0 else "b"
            elif e <= 9 and q < (10 - e) / 16:
                c = "F"
            else:
                if q < 0.012:
                    c = "B"
                elif q < 0.02:
                    c = "F"
                if (x - PX0) % 16 == 0 or (y - PY0) % 16 == 0:
                    if (x + y) % 4 == 0:
                        c = "F"
                for sx, sy, sr, sc in stains:
                    d = math.sqrt((x - sx) ** 2 + (y - sy) ** 2)
                    blood = sc == "r" and not red
                    if sr - 1.2 < d <= sr:
                        c = "D" if blood else "F"
                    elif d < sr - 1.2 and q < 0.28:
                        c = "r" if blood else "F"
            put(x, y, c)
    for px, py in ((24, 330), (440, 300), (200, 44)):  # zacieki tuszu przy krawędziach
        for yy in range(-1, 2):
            for xx in range(-1, 2):
                if xx * xx + yy * yy <= 1 + 0.6:
                    put(px + xx, py + yy, "V")
        put(px + 3, py + 1, "V")
        put(px - 2, py + 3, "V")
    return rows_of(g)


add("schem_parchment", parchment(False), "schematics",
    "pergamin Stołu kreślarskiego 445×323 (siatka 640×360, lewy górny róg 10,34) ×3; tło pod nim: 9p_stripes_pause")
add("schem_parchment_reduced", parchment(True), "schematics",
    "jak schem_parchment, plama krwi (437,200) → flesh (krew ograniczona)")


# ---------------------------------------------------------------- węzły (54×54 karta + 2 px na narożniki = 58×58)
NODE = 54
NW = NODE + 4  # ramka 58×58: karta od (2,2)


def node_frame(state: str) -> list:
    g = blank(NW, NW)
    o = 2

    def frame(x0: int, y0: int, w: int, h: int, c, pat=None) -> None:
        for i in range(w):
            for y in (y0, y0 + h - 1):
                if pat is None or pat(x0 + i, y):
                    g[y][x0 + i] = c
        for j in range(1, h - 1):
            for x in (x0, x0 + w - 1):
                if pat is None or pat(x, y0 + j):
                    g[y0 + j][x] = c

    def fill(x0: int, y0: int, w: int, h: int, c: str, pat=None) -> None:
        for j in range(h):
            for i in range(w):
                if pat is None or pat(x0 + i, y0 + j):
                    g[y0 + j][x0 + i] = c

    if state in ("bought", "available", "goal"):
        fill(o + 1, o + 1, NODE - 2, NODE - 2, "B")
        frame(o, o, NODE, NODE, "V")
        if state == "goal":  # wewnętrzna ramka z kropek `flesh` (cel w toku)
            frame(o + 1, o + 1, NODE - 2, NODE - 2, "F", lambda x, y: (x + y) % 2 == 0)
    elif state == "locked":  # szkic: kropkowana ramka `flesh-dark`, pergamin prześwituje
        frame(o, o, NODE, NODE, "f", lambda x, y: (x + y) % 2 == 0)
    elif state == "legendary":  # podwójna ramka void + scab, środek zakreskowany, nity w rogach
        fill(o + 1, o + 1, NODE - 2, NODE - 2, "b")
        fill(o + 3, o + 3, NODE - 6, NODE - 6, "f", lambda x, y: (x - y) % 4 == 0)
        frame(o, o, NODE, NODE, "V")
        frame(o + 2, o + 2, NODE - 4, NODE - 4, "D")
        for cx, cy in ((o, o), (o + NODE - 1, o), (o, o + NODE - 1), (o + NODE - 1, o + NODE - 1)):
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    if abs(dx) + abs(dy) <= 1:
                        g[cy + dy][cx + dx] = "V"
    if state == "available":  # znaczniki kreślarskie w rogach (poza kartą, 1 px odstępu)
        for cx, cy, sx, sy in ((0, 0, 1, 1), (NW - 1, 0, -1, 1), (0, NW - 1, 1, -1), (NW - 1, NW - 1, -1, -1)):
            for i in range(3):
                g[cy][cx + i * sx] = "V"
                g[cy + i * sy][cx] = "V"
    return rows_of(g)


for st in ("bought", "available", "goal", "locked", "legendary"):
    add(f"schem_node_{st}", node_frame(st), "schematics",
        f"ramka węzła Stołu – stan {st} (karta 54×54 od 2,2; rysunek 48×48 od 5,5) ×3")


def node_selected() -> list:
    g = blank(NW, NW)
    ln = 6
    for cx, cy, sx, sy in ((0, 0, 1, 1), (NW - 1, 0, -1, 1), (0, NW - 1, 1, -1), (NW - 1, NW - 1, -1, -1)):
        for i in range(ln):
            for t in (0, 1):  # narożnik 2 px grubości
                g[cy + t * sy][cx + i * sx] = "r"
                g[cy + i * sy][cx + t * sx] = "r"
    return rows_of(g)


add("schem_node_selected", node_selected(), "schematics",
    "wybrany węzeł: narożniki 6×2 px `blood` na ramce 58×58 (nakładka) ×3")

add("schem_seal", [  # pieczęć woskowa (kupiony schemat) – prawy dolny róg karty
    "...VVVVV...",
    "..VDrrrrDV.",
    ".VDrBrrrrDV",
    "VDrBrrrrrrD" + "",
    "VDrrrrbrrrD",
    "VDrrrbBbrrD",
    "VDrrrrbrrrD",
    "VDrrrrrrrDV",
    ".VDrrrrrDV.",
    "..VDDDDDV..",
    "...VVVVV...",
], "schematics", "pieczęć woskowa `blood`/`scab` z blikiem `bone` – węzeł BOUGHT (×3)")
add("schem_seal_goal", [  # pieczęć celu: klepsydra na `void`
    "...VVVVV...",
    "..VDVVVVDV.",
    ".VDbbbbbVDV",
    "VDVVbbbVVVD",
    "VDVVVbVVVVD",
    "VDVVVbVVVVD",
    "VDVVbVbVVVD",
    "VDVbbbbbVVD",
    ".VDVVVVVVD.",
    "..VDDDDDDV.",
    "...VVVVV...",
], "schematics", "pieczęć celu (klepsydra `bone-shade` na `void`, obręcz `scab`) – węzeł GOAL, środek dolnej krawędzi (×3)")
add("schem_ink_blot", [  # kleks tuszu (klatka statyczna; rozlewanie 6 kl. – Animator)
    "....VV.......",
    "..VVVVV...V..",
    ".VVVVVVV.....",
    "VVVVVVVVVV...",
    ".VVVVVVVVVV..",
    "..VVVVVVVV...",
    "V..VVVVVV..V.",
    "....VV.VV....",
    ".........V...",
], "schematics", "kleks tuszu `void` na pergaminie (zakup schematu, klatka końcowa) ×3")


# ---------------------------------------------------------------- karta oferty schematu 120×172 (jak Karta Losu ×2)
def offer_card() -> list:
    w, h = 120, 172
    g = blank(w, h)
    for y in range(h):
        for x in range(w):
            g[y][x] = "B"
    # ramka: 2 px void (obrys), 3 px flesh (ramka oferty), 1 px flesh-dark (wewnętrzny cień)
    for y in range(h):
        for x in range(w):
            e = min(x, y, w - 1 - x, h - 1 - y)
            if e <= 1:
                g[y][x] = "V"
            elif e <= 4:
                g[y][x] = "F" if not (e == 2 and (x < 6 or y < 6)) else "b"  # blik z lewej-góry
            elif e == 5:
                g[y][x] = "f"
    # okno ilustracji 108×72 od (6,6) – pergamin bone-shade w kratkę co 8 px (rysunek ×3 kładzie scena)
    for y in range(6, 78):
        for x in range(6, 114):
            g[y][x] = "F" if ((x - 6) % 8 == 0 or (y - 6) % 8 == 0) and (x + y) % 2 == 0 else "b"
    for x in range(6, 114):
        g[78][x] = "V"
    # pasek nazwy (tekst robi UI) i podpis rodzina/tier – linie kreślarskie
    for x in range(10, 110):
        if x % 2 == 0:
            g[100][x] = "f"
    for x in range(10, 110):
        g[150][x] = "f" if x % 2 == 0 else g[150][x]
    return rows_of(g)


add("schem_offer_card", offer_card(), "schematics",
    "karta oferty schematu 120×172 ×2 (= 240×344, jak FateCard): ramka `flesh`, okno ilustracji 108×72 od 6,6 "
    "(scena kładzie schem_ink_<id> 48×48 ×3 = 144 px w oknie 216×144), nazwa/opis/cena – tekst UI")


# ---------------------------------------------------------------- ikony 16×16: Seria, tier
def stamp(g: list, sprite: list, ox: int, oy: int) -> None:
    for y, r in enumerate(sprite):
        for x, c in enumerate(r):
            if c != ".":
                g[oy + y][ox + x] = c


FIG7 = ["..VVV..", ".VBBbV.", ".VVbVV.", ".VBbbV.", "..VVV..", ".VfffV.", "VfFffDV", "VfFffDV", "VfFffDV",
        "VVVVVVV"]
FIG5 = [".VVV.", "VBBbV", "VVbVV", "VBbbV", ".VVV.", "VfffV", "VFffV", "VFfDV", "VFfDV", "VVVVV"]
g = blank(16, 16)
stamp(g, FIG7, 1, 3)
stamp(g, FIG7, 8, 3)
add("icon_series_2", rows_of(g), "ui", "Seria 2 – dwie zamaskowane ofiary naraz (plakietka na płycie, Budowa), 16×16 ×2")
g = blank(16, 16)
stamp(g, FIG5, 0, 4)
stamp(g, FIG5, 10, 4)
stamp(g, FIG5, 5, 3)
add("icon_series_3", rows_of(g), "ui", "Seria 3 – trzy zamaskowane ofiary naraz, 16×16 ×2")

CHEV = ["......VVVV......", ".....VBBbFV.....", "....VBFVVFfV....", "...VBFV..VFfV...", "..VBFV....VFfV..",
        "..VVV......VVV.."]
for t, offs in ((1, [5]), (2, [3, 7]), (3, [1, 5, 9])):
    g = blank(16, 16)
    for oy in reversed(offs):  # górna na wierzchu
        stamp(g, CHEV, 0, oy)
    add(f"icon_tier_{t}", rows_of(g), "ui", f"tier {t} – {t}× szewron (kość, światło z lewej), 16×16 ×2")


# ---------------------------------------------------------------- Q-093: ikony pomieszczeń 16×16, żetony Szału/Łaski
add("icon_room_choir", [  # Chór: ławka z wysokim oparciem i trzema świecami (map_choir)
    "..V....V....V...",
    ".VBV..VBV..VBV..",
    ".VbV..VbV..VbV..",
    "VVVVVVVVVVVVVVV.",
    "VBbbbbbbbbbbbFV.",
    "VFffffffffffffV.",
    "VVVVVVVVVVVVVVV.",
    "VfV.VfV.VfV.VfV.",
    "VfV.VfV.VfV.VfV.",
    "VVVVVVVVVVVVVVVV",
    "VBbbbbbbbbbbbbFV",
    "VFfffffffffffffV",
    "VVVVVVVVVVVVVVVV",
    ".VDV........VDV.",
    ".VDV........VDV.",
    ".VVV........VVV.",
], "rooms", "Chór (ławka z oparciem, świece) – ROOMS, mapa Zaplecza, 16×16 ×2")
add("icon_room_alembic", [  # Alembik: kopuła z dzióbkiem nad ogniem
    ".....VV.........",
    "....VbBV........",
    "...VBbbFVVVV....",
    "..VBbbbbFFFbVV..",
    "..VBbbbbFVVVVbV.",
    "..VbbbbbfV...VfV",
    "...VFFFfV....VfV",
    "...VVVVVV...VVVV",
    "..VAaAAAvV..VAaV",
    ".VAaAAAAAvV.VAAV",
    ".VaAAAAAAvV.VAvV",
    ".VAAAAAAAvV.VVVV",
    "..VAAAAAvV......",
    "..VVrVBVrV......",
    "...VrBbrV.......",
    "..VVVVVVVV......",
], "rooms", "Alembik (miedziana kopuła, kocioł, płomień) – ROOMS, 16×16 ×2")
add("icon_room_hooks", [  # Hakownia: belka z dwoma hakami
    "VVVVVVVVVVVVVVVV",
    "VBbbbbbbbbbbbbFV",
    "VFfffffffffffffV",
    "VVVVVVVVVVVVVVVV",
    "...VaV....VaV...",
    "...VaV....VaV...",
    "...VaV....VaV...",
    "..VaAV...VaAV...",
    ".VaVAV..VaVAV...",
    ".VaVVaV.VaVVaV..",
    ".VaV.VaVVaV.VaV.",
    ".VAV.VAVVAV.VAV.",
    "..VaVaAV.VaVaAV.",
    "...VAAV...VAAV..",
    "....VV.....VV...",
    "................",
], "rooms", "Hakownia (belka, haki z żelaza, bez krwi) – ROOMS, 16×16 ×2")
add("icon_room_furnace", [  # Piec: ceglany łuk z ogniem i kominem
    ".........VVV....",
    ".........VAV....",
    "....VVVVVVAVV...",
    "...VDfDDfDDfDV..",
    "..VfDDfDDfDDfDV.",
    "..VDDVVVVVVDDfV.",
    ".VfDV......VDDfV",
    ".VDfV.....rVfDDV",
    ".VDDV..r..rVDfDV",
    ".VfDV.rFr.rVDDfV",
    ".VDfVrFBFrrVfDDV",
    ".VDDVrBBBFrVDfDV",
    ".VfDVVVVVVVVDDfV",
    ".VDDfDDfDDfDDfDV",
    ".VVVVVVVVVVVVVVV",
    "................",
], "rooms", "Piec (ceglany łuk `scab`/`flesh-dark`, płomień `blood`/`flesh`/`bone`) – ROOMS, 16×16 ×2")
add("icon_room_scrapyard", [  # Złomowisko: kupka złomu z zębatką i dźwignią
    "..........VVV...",
    ".........VaAV...",
    "...V.V..VaAV....",
    "..VaVaV.VAV.....",
    ".VaAAAaVAV......",
    "VaAVVVAaVV......",
    ".VAVvVAVfV......",
    "VaAVVVAaVfV.....",
    ".VAAAAAVVVfVV...",
    "..VAVAVVfFVVfV..",
    "...V.VVFfVaAVfV.",
    "....VFfVVaAAAVfV",
    "...VFfVaAAvAAAVV",
    "..VFfVaAAAAvAAAV",
    ".VVVVVVVVVVVVVVV",
    "................",
], "rooms", "Złomowisko (zębatka, belka, kupka złomu) – ROOMS, 16×16 ×2")
add("chip_frenzy", [  # Szał: zębatka z płonącym rdzeniem i smugami pędu (Maszyny szybciej)
    "................",
    "........V.V.....",
    ".......VaVaV....",
    "......VaAAAaV.V.",
    ".VVV.VaAVVVAaVaV",
    "......VAVrrVAAAV",
    "VVVV.VaVrFrrVaV.",
    ".....VAVrrrDVAV.",
    "..VVVVaAVDDVAaV.",
    "......VAaVVVaAAV",
    "......VVAAaAAVV.",
    ".......VaVAVaV..",
    "........V.V.V...",
    "................",
    "................",
    "................",
], "counter", "żeton Szału (FURY) 16×16: zębatka `ash-light` z rdzeniem `blood`, smugi pędu – EffectChip ×2")
add("chip_grace", [  # Łaska: aureola nad jasną kroplą (zieleń = łaska)
    "....VVVVVVVV....",
    "..VVGGGGGGGGVV..",
    ".VGgVVVVVVVVgGV.",
    "..VVg......gVV..",
    "....VVVVVVVV....",
    ".......VV.......",
    "......VBbV......",
    ".....VBbbbV.....",
    "....VBbbbbbV....",
    "....VBbbbbbV....",
    "...VBBbbbbbFV...",
    "...VBbbbbbbFV...",
    "....VbbbbbFV....",
    ".....VFFFFV.....",
    "......VVVV......",
    "................",
], "counter", "żeton Łaski (GRACE) 16×16: aureola `grace`/`grace-dark` nad kroplą `bone` – EffectChip ×2")


def main() -> int:
    srcs = []
    for sid, (rows, folder, note) in OUT.items():
        used = sorted({c for r in rows for c in r} - {"."})
        legend = {".": None}
        legend.update({c: LETTERS[c] for c in used})
        src = {"id": sid, "out": f"assets/sprites/{folder}/{sid}.png", "note": note + " (M5, placeholder)",
               "legend": legend, "frames": [rows]}
        p = ROOT / f"art/src/{sid}.json"
        p.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        srcs.append(p)
    for p in srcs:
        big = p.name.startswith("schem_parchment")
        cmd = [sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(p)]
        if not big:
            cmd += ["--preview", "8"]
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode:
            print(p.name, r.stdout, r.stderr, file=sys.stderr)
            return 1
    print(f"M5: {len(srcs)} sprite'ów")
    return 0


if __name__ == "__main__":
    sys.exit(main())
