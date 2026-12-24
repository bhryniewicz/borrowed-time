#!/usr/bin/env python3
"""Dół prawego panelu v6 (24.12.2026, autor: zakładki na KAMIENNYCH TABLICZKACH wtopionych w dzisiejszy mur) – ROBOCZE.

Wszystko z pikseli samej ramy v6 (kafle bębnów, belka, kolumna, cegły), ściśle w jej rampie szarości:
* side-panel-{top,fill,bottom}-wall.png – rama bez trzech łuków i bez czaszki nad bębnami (pusta wnęka; stoi w niej
  PanelHood): gładki mur między filarami (widać go tylko na oknie
  wyższym niż 16:9, nad wnęką) i cokół bez podstaw kolumn. Oryginały z łukami (side-panel-{top,fill,bottom}.png)
  zostają nietknięte – czytają je inne generatory. `fill` = 120 px (dwa rzędy cegieł);
* tabs/tab-bay.png – wnęka zakładek: czwarty rząd okna bębnów – belka spod liczników jako nadproże, dwie rozsunięte
  kolumny (te same co w łukach), parapet w linii cokołów filarów, ciemne tło;
  rysuje ją PanelTabs przy dolnej krawędzi panelu (BAY_Y);
* tabs/tab-stones.png – arkusz 3 × 4: kolumny = MASZYNY, SKLEP, ALEMBIK (trzy różne kafle bębna), wiersze = spoczynek,
  najechana, wciśnięta / otwarta, zablokowana. Płyta stoi w komórce zawsze tak samo – przesunięcie robi gra;
* tabs/tab-<id>-stone.png (i alembic-ready-stone) – ikony spoczynku: szare jak dotąd, z cienkim jaśniejszym brzegiem od
  strony światła, żeby nie ginęły na kamieniu;
* tabs/tab-stud.png – znacznik „czeka coś nowego”: 3 klatki 18 × 18 (żar rośnie).
`--p2` – druga propozycja (trzy płytkie nisze z niskim łukiem) zamiast P1, zapis tylko do podanego katalogu.

  python3 art/v3/gen_side_panel_tabs.py [--p2 --out KATALOG] ; potem godot --headless --import
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/ui/side_panel/v6"
P2 = "--p2" in sys.argv
OUT = Path(sys.argv[sys.argv.index("--out") + 1]) if "--out" in sys.argv else SRC
W, H, TOP_H = 519, 1080, 956
NAMES = ["void-deep", "iron-shadow", "void", "pause-stripe", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark"]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
RGB = np.array([[int(TOK[n][i:i + 2], 16) for i in (1, 3, 5)] for n in NAMES])
VD, IS, VO, PS, V2, WS, PA, AL, FD = range(9)
rng = np.random.default_rng(2412)

frame = Image.new("RGB", (W, H))
frame.paste(Image.open(SRC / "side-panel-top.png").convert("RGB"), (0, 0))
frame.paste(Image.open(SRC / "side-panel-bottom.png").convert("RGB"), (0, TOP_H))
FR = np.asarray(frame).astype(int)
IX = ((FR[:, :, None] - RGB) ** 2).sum(-1).argmin(-1)      # rama jako indeksy rampy

# --- wspólne ---
Y0, Y1 = 826, 1002                                         # od belki pod licznikami do cokołu
FREE = [(826, 843, 108, 413), (843, 879, 111, 411), (879, 961, 106, 417), (961, 1002, 109, 412)]  # między filarami


def free_mask():
    m = np.zeros((H, W), bool)
    for y0, y1, x0, x1 in FREE:
        m[y0:y1, x0:x1] = True
    return m


def tile(a, h, w):
    """Powiela wycinek z odbiciem – bez szwu."""
    a = np.concatenate([a, a[::-1]], 0)
    a = np.concatenate([a, a[:, ::-1]], 1)
    return np.tile(a, (h // a.shape[0] + 1, w // a.shape[1] + 1))[:h, :w]


ROCK = tile(IX[884:955, 60:98], H, W)                      # kamień trzonu filaru
DARK = tile(np.minimum(IX[912:985, 232:290], VO), H, W)    # tło dawnej wnęki
yy, xx = np.mgrid[0:H, 0:W]


def bricks(ix):
    """Mur między filarami: rząd 60 px, spoina 5 px, obłe rogi i jaśniejsza górna krawędź – jak cegły po bokach ramy."""
    def noise(s):
        n = gaussian_filter(rng.standard_normal((H, W)), s)
        return n / n.std()
    soft, grain, rough = noise(9), noise(1.4), noise(2.2)
    out = np.full((H, W), VD)
    for k in range(-1, 6):
        row = 820 + k * 60
        cuts = [96, 187, 262, 335, 424] if k % 2 == 0 else [96, 152, 225, 299, 374, 424]
        for a, b in zip(cuts, cuts[1:]):
            x0, x1, y0, y1 = a + 2.5, b - 2.5, row, row + 55
            qx, qy = np.abs(xx - (x0 + x1) / 2) - (x1 - x0) / 2 + 5, np.abs(yy - (y0 + y1) / 2) - (y1 - y0) / 2 + 5
            d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - 5 + rough * 0.7
            m, tone = d < 0, soft * 0.5 + grain * 0.6 + rng.uniform(-0.5, 0.2)
            out[m] = VO
            out[m & (tone > 0.5)] = V2
            out[m & (yy < y0 + 4) & (yy > y0 + 1) & (tone > -0.4)] = WS
            out[m & (d > -2) & (yy > y1 - 3)] = IS
    return out


def octagon(x, y, w, h, k):
    X, Y = x + w - 1, y + h - 1
    return (xx >= x) & (xx <= X) & (yy >= y) & (yy <= Y) & (xx - x + yy - y >= k) & (X - xx + yy - y >= k) \
        & (xx - x + Y - yy >= k) & (X - xx + Y - yy >= k)


def put(dst, src, x, y):
    m = src >= 0
    dst[y:y + src.shape[0], x:x + src.shape[1]][m] = src[m]


# --- cokół ---
def plinth(ix):
    """Trzy równe bloki pod wnęką z dawnych odcinków między podstawami kolumn (krawędź 1005–1009, spoiny pionowe)."""
    seg = IX[1002:1050, 234:288]                           # sam środek odcinka, bez spoin
    wide = np.concatenate([seg, seg[:, ::-1]], 1)
    for a, b in [(127, 214), (218, 303), (307, 392)]:
        ix[1002:1050, a:b] = wide[:, :b - a]
        ix[1005:1046, a] = ix[1005:1046, b - 1] = VO
    for a, b in [(214, 218), (303, 307)]:
        ix[1002:1050, a:b] = np.minimum(ix[1002:1050, a:b], IS)
        ix[1005:1046, a:b] = VD
    return ix


# --- wnęka P1: gzyms na dwóch kolumnach ---
def column(h):
    """Prawdziwa kolumna z dawnych łuków, trzon wydłużony odbiciem; −1 = przezroczyste."""
    c = IX[903:1003, 189:223].copy()                       # 34 px: głowica 17, trzon, podstawa 11
    cap, shaft, base = c[:17], c[22:84], c[89:]
    body = h - 28
    mid = np.tile(np.concatenate([shaft, shaft[::-1]], 0), (3, 1))[:body].copy()
    mid[:, :6] = mid[:, -6:] = -1                          # poza trzonem tło wnęki
    for part in (cap, base):
        part[part <= IS] = VD
    return np.concatenate([cap, mid, base], 0)


def bay_p1():
    """Czwarty rząd okna bębnów: belka spod liczników jest nadprożem, pod nią dwie kolumny, na dole parapet w jednej
    linii z cokołami filarów (SILL_Y). Tło i cień wokół płyt jak między kaflami bębnów."""
    ix = DARK.copy()
    fade = np.clip((858 - yy) / 16 + (rng.random((H, W)) - 0.5) * 0.9, 0, 2).round().astype(int)
    ix = np.maximum(ix - fade, VD)                         # cień nadproża
    holes = np.zeros((H, W), bool)
    for c in P1_C:
        holes |= octagon(c - ST_W // 2, STONE_Y, ST_W, ST_H, 9)
    d = distance_transform_edt(~holes)
    ix[d <= 6] = np.minimum(ix[d <= 6], IS)
    ix[d <= 3] = VD
    ix[826:830] = VD
    col = column(SILL_Y - 830)
    put(ix, col, 116 - 17, 830)
    put(ix, col[:, ::-1], 406 - 17, 830)
    # parapet: ta sama belka co między oknami panelu, pod nią cofnięty rząd bloków w cieniu
    ix[SILL_Y - 2:SILL_Y] = VD
    ix[SILL_Y:SILL_Y + 24, 104:416] = IX[802:826, 104:416]
    y0 = SILL_Y + 24
    ix[y0:Y1] = np.clip(ROCK[y0:Y1] - 1, VO, V2)
    ix[y0:y0 + 3] = VD
    ix[y0 + 3:y0 + 6] = IS
    for a, b in [(214, 218), (303, 307)]:                  # spoiny w osi spoin cokołu
        ix[y0:Y1, a:b] = VD
    ix[Y1 - 2:Y1] = VD
    return ix


# --- wnęka P2: trzy płytkie nisze z niskim łukiem ---
P2_C, P2_HALF, P2_SPRING, P2_APEX = [161, 261, 361], 44, 890, 838


def bay_p2():
    ix = np.minimum(ROCK, PA).copy()
    inside = np.zeros((H, W), bool)
    rise = P2_SPRING - P2_APEX
    r = (P2_HALF ** 2 + rise ** 2) / (2 * P2_HALF)
    for c in P2_C:
        inside |= (np.abs(xx - c) <= P2_HALF) & (yy >= P2_SPRING)
        up = (yy < P2_SPRING) & (yy >= P2_APEX)
        inside |= up & (np.hypot(xx - (c - P2_HALF + r), yy - P2_SPRING) <= r) \
            & (np.hypot(xx - (c + P2_HALF - r), yy - P2_SPRING) <= r)
    d = distance_transform_edt(~inside)
    ix[d > 7] = np.maximum(ix[d > 7] - 2, IS)              # tło nad łukami ciemniejsze
    ix[(d > 7) & (d <= 9)] = VD
    ix[(d > 1) & (d <= 7)] = np.minimum(ix[(d > 1) & (d <= 7)] + 1, PA)
    ix[(d > 5) & (d <= 7) & (yy < P2_SPRING)] = AL
    ix[(d > 0) & (d <= 1)] = AL
    back = np.maximum(DARK - np.clip((P2_SPRING - yy) / 24 + (rng.random((H, W)) - 0.5) * 0.9, 0, 2).round().astype(int), VD)
    ix[inside] = back[inside]
    ix[826:832] = VD
    return ix


# --- tabliczki ---
ST_W, ST_H, SIDE = (78, 120, 0) if not P2 else (82, 106, 7)
CELL = (ST_W + 10, ST_H + SIDE + 9)                        # komórka arkusza: 4 px marginesu z lewej i góry
P1_C, STONE_Y = [175, 261, 347], 834                       # środki tabliczek i góra płyty (px ramy)
BAY_Y = 802                                                # góra belki pod licznikami = góra obrazka wnęki
SILL_Y = 961                                               # góra parapetu = góra cokołów filarów
CELLS = [(115, 357), (215, 357), (315, 357)]               # pola bębna: lewy górny róg płyty (środkowy rząd)


def slab(i):
    """Kafel bębna i (prawdziwe piksele): węższy o parę px w środku, wydłużony w pionie odbiciem środka."""
    x, y = CELLS[i]
    c = IX[y:y + 97, x:x + 87]
    c = np.concatenate([c[:, :ST_W // 2], c[:, 87 - (ST_W - ST_W // 2):]], 1)
    n = ST_H - 97
    mid = c[34:34 + n][::-1]
    return np.concatenate([c[:48], mid, c[48:]], 0)


def stone(i, state):
    """Płyta w komórce – kafel bębna z jego własną krawędzią, wpuszczony w mur (cień wokół ma wnęka). Wciśnięta:
    ciemniejsza, cień nadproża wchodzi na lico."""
    cw, ch = CELL
    ix = np.full((H, W), -1)
    x, y, k = 4, 4, 9
    ix[octagon(x - 2, y - 2, ST_W + 4, ST_H + SIDE + 4, k + 1)] = VD
    if SIDE:
        m = octagon(x, y, ST_W, ST_H + SIDE, k)
        ix[m] = np.clip(ROCK[m] - 1, VO, WS)
        ix[octagon(x, y, ST_W, ST_H + 2, k)] = VD
    face = octagon(x, y, ST_W, ST_H, k)
    body = np.full((H, W), PA)
    body[y:y + ST_H, x:x + ST_W] = slab(i)
    body = np.clip(body, WS, FD)
    d = distance_transform_edt(face)
    soft = gaussian_filter(rng.standard_normal((H, W)), 3)
    edge = (d > 1) & (d <= 3)
    if state == "hover":
        body = np.where(face & (d > 3), np.minimum(body + 1, AL), body)
        body[edge] = np.where((xx - x + (yy - y) < (ST_W + ST_H) * 0.5)[edge], FD, AL)
    if state == "down":
        body = np.maximum(np.minimum(body, PA) - 1, V2)
        body[face & (yy < y + 6 + (soft > 0.03))] = IS     # cień muru na wciśniętej płycie
        body[face & (xx < x + 3)] = IS
    if state == "off":
        body = np.maximum(np.minimum(body, PA) - 2, PS)
    ix[face] = body[face]
    # rowek na dole: pasek barwy otwartej zakładki rysuje gra
    gx, gy = x + 15, y + ST_H - 19
    ix[gy:gy + 7, gx:gx + ST_W - 30] = VD
    ix[gy + 7, gx:gx + ST_W - 30] = {"hover": FD, "off": V2}.get(state, AL)
    ix[gy + 1:gy + 6, gx + 1:gx + ST_W - 31] = IS
    return ix[:ch, :cw]


def rgba(ix):
    a = np.dstack([RGB[np.maximum(ix, 0)], np.where(ix >= 0, 255, 0)])
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def save(im, name):
    p = OUT / name
    p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p, optimize=True)
    print(name, im.size)


# rama bez łuków
wall = FR.copy()
free = free_mask()
b = RGB[bricks(IX)]
b[826:830] = RGB[VD]
wall[free] = b[free]
pl = RGB[plinth(IX.copy())]
wall[1002:1050, 127:392] = pl[1002:1050, 127:392]
sys.path.insert(0, str(ROOT / "art/v3/three/panel_hood"))
import pack as hood                                       # noqa: E402 – ta sama wnęka, którą kaptur ma pod sobą
nc, na = hood.niche(1)                                     # czaszka z łuku zamalowana: przy przemianie bonusu nie wychodzi
sl_ = np.s_[hood.Y:hood.Y + hood.H, hood.X:hood.X + hood.W]
wall[sl_] = (wall[sl_] * (1 - na[..., None]) + nc * na[..., None]).round()
WALL = Image.fromarray(wall.astype(np.uint8), "RGB").convert("RGBA")
save(WALL.crop((0, 0, W, TOP_H)), "side-panel-top-wall.png")
save(WALL.crop((0, TOP_H, W, H)), "side-panel-bottom-wall.png")
fill = np.tile(FR[TOP_H - 24:TOP_H], (5, 1, 1))
cont = RGB[bricks(IX)]
rows = [836 + (y - 836) % 120 for y in range(TOP_H, TOP_H + 120)]
fill[:, 109:412] = cont[rows][:, 109:412]
save(Image.fromarray(fill.astype(np.uint8), "RGB").convert("RGBA"), "side-panel-fill-wall.png")

# wnęka (przezroczysta poza światłem między filarami)
bay = bay_p2() if P2 else bay_p1()
bay[~free] = -1
if not P2:                                                 # nadproże: na 16:9 te same piksele co rama, na wyższym
    bay[BAY_Y:Y0, 108:412] = IX[BAY_Y:Y0, 108:412]         # oknie wnęka zjeżdża z dołem ramy i niesie własną belkę
save(rgba(bay[Y0 if P2 else BAY_Y:Y1, 104:418]), "tabs/tab-bay.png")

# arkusz tabliczek
sheet = np.full((CELL[1] * 4, CELL[0] * 3), -1)
for r, st in enumerate(["idle", "hover", "down", "off"]):
    for i in range(3):
        sheet[r * CELL[1]:(r + 1) * CELL[1], i * CELL[0]:(i + 1) * CELL[0]] = stone(i, st)
save(rgba(sheet), "tabs/tab-stones.png")

# ikony spoczynku: szara bryła bez zmian, 1 px `flesh` tam, gdzie jej jasna część styka się z konturem z góry / lewej
# (jaśniejszej szarości w palecie nie ma; całe wypełnienie `flesh` udawałoby otwarty SKLEP)
RIM = tuple(int(TOK["flesh"][i:i + 2], 16) for i in (1, 3, 5))
for n in ["machines", "shop", "alembic", "alembic-ready"]:
    a = np.array(Image.open(SRC / f"tabs/tab-{n}.png").convert("RGBA"))
    body = (a[..., :3] == RGB[AL]).all(-1) & (a[..., 3] > 0)
    dark = (a[..., :3] == RGB[VD]).all(-1) | (a[..., 3] == 0)
    rim = np.zeros_like(body)
    for step in ((1, 0), (0, 1), (1, 1)):
        rim |= np.roll(dark, step, (0, 1))
    second = np.zeros_like(body)                           # duże, spokojne bryły (worek, butelka): brzeg 2 px
    if n != "machines":
        for step in ((1, 0), (0, 1), (1, 1)):
            second |= np.roll(rim & body, step, (0, 1))
    a[body & second, :3] = RGB[FD]
    a[body & rim, :3] = RIM
    save(Image.fromarray(a), f"tabs/tab-{n}-stone.png")

# znacznik „czeka coś nowego”: czerwony kamień w żelaznej oprawie wbity w róg tabliczki; 3 klatki – żar rośnie
SR = 18
sy, sx = np.mgrid[0:SR, 0:SR] + 0.5 - SR / 2
sr = np.hypot(sx, sy)
stud = np.zeros((SR, SR * 3, 4), np.uint8)
for i, (lo, mid, hi) in enumerate([("scab-deep", "scab", "blood"), ("scab", "blood", "alarm"),
                                   ("blood", "alarm", "flesh")]):
    f = np.zeros((SR, SR, 4), np.uint8)
    for m, n in [(sr <= 9, "void-deep"), ((sr <= 8) & (sx + sy <= 1), "flesh-dark"), ((sr <= 8) & (sx + sy > 1), "panel"),
                 (sr <= 6.2, "void-deep"), (sr <= 5.2, lo), (np.hypot(sx + 0.8, sy + 0.8) <= 3.9, mid),
                 (np.hypot(sx + 1.5, sy + 1.5) <= 1.6, hi)]:
        f[m] = [int(TOK[n][k:k + 2], 16) for k in (1, 3, 5)] + [255]
    stud[:, i * SR:(i + 1) * SR] = f
save(Image.fromarray(stud), "tabs/tab-stud.png")

# położenia dla gry (PanelTabs, PanelTabButton) – dopisane do slotów ramy; po gen_side_panel_v6.py uruchom ten skrypt
if not P2 and OUT == SRC:
    f = SRC / "side-panel-slots.json"
    sl = json.loads(f.read_text())
    icons = {}
    for k, c in zip(["tab_machines", "tab_shop", "tab_soon"], P1_C):
        sl[k] = [c - 43, STONE_Y - 4, 86, SILL_Y - STONE_Y + 4]
        icons[k] = [c, STONE_Y + (ST_H - 17) // 2 + 1]
    sl["_tab_icon_c"] = icons
    sl["_tab_stone"] = {"y": STONE_Y - 4, "icon_x": 4 + ST_W // 2, "cell": list(CELL), "face": [4, 4, ST_W, ST_H, 9],
                        "bar": [4 + 15 + 1, 4 + ST_H - 19 + 1, ST_W - 32, 5]}
    sl["_tab_bay"] = [104, BAY_Y]
    f.write_text(json.dumps(sl, indent=1, ensure_ascii=False) + "\n")
