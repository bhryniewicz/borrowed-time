"""Generator klatek animacji Wahadła HD (pendulum).

Uruchom: python3 art/anim/pendulum/_gen.py, potem tools/art/anim.py build dla każdego JSON-a.

Źródło: art/src/trap_pendulum_hd.json (33×48). Mocowanie (belka y0–5, płytki y6–11 przy x10–12 i x20–22)
stoi; ramię (oko, drąg) i ostrze obracają się razem wokół piksela (16, 9) – obrót najbliższym sąsiadem,
potem sprzątanie (obrys VOID 1 px, bez dziur i zgubionych pikseli). Kąt > 0 = ostrze w prawo.
"""
import json
import math
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SRC = json.loads((ROOT / "art/src/trap_pendulum_hd.json").read_text(encoding="utf-8"))["frames"][0]

# Litery siatki grafika → litery palety animacji (system designu).
MAP = {".": ".", "V": "V", "v": "v", "A": "A", "L": "a", "B": "B", "b": "b", "S": "F", "F": "f"}
PX, PY = 16, 9           # oś obrotu w siatce źródłowej
SW, SH = 33, 48
PAD = 20                 # poszerzenie kadru z każdej strony (mocowanie zawsze w tym samym miejscu)
W, H = SW + 2 * PAD, SH + 8   # 8 rzędów pod ostrzem: rozprysk, krople i plama na podłodze
OX = PAD                 # przesunięcie siatki źródłowej w kadrze
FLOOR = H - 1


def is_mount(x, y):
    return y <= 5 or (6 <= y <= 11 and (10 <= x <= 12 or 20 <= x <= 22))


def src_px(x, y, moving):
    if not (0 <= x < SW and 0 <= y < SH):
        return "."
    if is_mount(x, y) == moving:
        return "."
    return MAP[SRC[y][x]]


def blank():
    return [["."] * W for _ in range(H)]


def rotated_layer(deg):
    """Ruchoma część obrócona o deg (odwrotne mapowanie, najbliższy sąsiad)."""
    t = math.radians(deg)
    c, s = math.cos(t), math.sin(t)
    out = blank()
    for y in range(H):
        for x in range(W):
            dx, dy = x - OX - PX, y - PY
            sx = dx * c - dy * s
            sy = dx * s + dy * c
            out[y][x] = src_px(round(sx + PX), round(sy + PY), True)
    return clean(out) if deg else out


def n4(g, x, y):
    for ax, ay in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
        yield g[ay][ax] if 0 <= ax < W and 0 <= ay < H else "."


def clean(g):
    # 1) zgubione piksele: bez żadnego sąsiada (4) – usuń
    for y in range(H):
        for x in range(W):
            if g[y][x] != "." and all(n == "." for n in n4(g, x, y)):
                g[y][x] = "."
    # 2) dziury: pusty piksel z ≥3 pełnymi sąsiadami – wypełnij najczęstszym kolorem sąsiadów
    for _ in range(2):
        for y in range(H):
            for x in range(W):
                if g[y][x] == ".":
                    ns = [n for n in n4(g, x, y) if n != "."]
                    if len(ns) >= 3:
                        g[y][x] = max(set(ns), key=ns.count)
    # 3) obrys: kolorowy piksel stykający się (4) z pustym → VOID na pustym
    add = []
    for y in range(H):
        for x in range(W):
            if g[y][x] == ".":
                if any(n not in (".", "V") for n in n4(g, x, y)):
                    add.append((x, y))
    for x, y in add:
        g[y][x] = "V"
    # 4) pojedyncze kolorowe piksele w obrysie (z ≥3 sąsiadami V i pustym obok) → V, żeby krawędź była gładka
    for y in range(H):
        for x in range(W):
            ch = g[y][x]
            if ch not in (".", "V"):
                ns = list(n4(g, x, y))
                if ns.count("V") >= 3:
                    g[y][x] = "V"
    # 5) wystające ogonki obrysu: V z jednym niepustym sąsiadem (4) – usuń
    for _ in range(2):
        for y in range(H):
            for x in range(W):
                if g[y][x] == "V" and sum(n != "." for n in n4(g, x, y)) <= 1:
                    g[y][x] = "."
    return g


def mount_layer():
    out = blank()
    for y in range(SH):
        for x in range(SW):
            ch = src_px(x, y, False)
            if ch != ".":
                out[y][x + OX] = ch
    return out


MOUNT = mount_layer()


def pose(deg):
    g = rotated_layer(deg)
    for y in range(H):
        for x in range(W):
            if MOUNT[y][x] != ".":
                g[y][x] = MOUNT[y][x]   # płytki mocowania przed okiem ramienia
    return g


def tip(deg, r=37.5):
    t = math.radians(deg)
    return OX + PX + r * math.sin(t), PY + r * math.cos(t)


def put(g, x, y, ch, over=False):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < W and 0 <= y < H and (over or g[y][x] == "."):
        g[y][x] = ch


def smear(g, a0, a1):
    """Smuga bone-shade po torze dolnej krawędzi ostrza (od a0 do a1), tylko na pustych pikselach."""
    steps = int(abs(a1 - a0) * 2) + 1
    for i in range(steps + 1):
        a = a0 + (a1 - a0) * i / steps
        for r in (35.5, 36.5, 37.5, 38.5):
            if r < 37 and i < steps * (0.5 if r < 36 else 0.3):
                continue   # smuga zwęża się ku początkowi ruchu
            x, y = tip(a, r)
            put(g, x, y, "b")


# Rozprysk w układzie biegunowym wokół osi: promień 40–47 (poza ostrzem), kąty po stronie za ostrzem
# (ostrze idzie w prawo, krew bryzga w lewo-w dół z rany pod krawędzią) + kilka kropel przed ostrzem.
# (kąt względem ostrza, promień, litera) – ręcznie ustawiony wachlarz, deterministyczny.
SPRAY_HIT = [(-2, 40, "R"), (-4, 40, "r"), (-6, 41, "R"), (-3, 41, "R"), (-8, 41, "R"), (-10, 42, "r"),
             (-5, 42, "R"), (-12, 42, "R"), (-7, 43, "r"), (-14, 43, "R"), (-9, 44, "R"), (-16, 44, "r"),
             (-12, 45, "R"), (-18, 45, "R"), (-20, 44, "r"), (-15, 46, "r"), (-22, 46, "R"), (-24, 45, "R"),
             (-11, 47, "r"), (0, 41, "r"), (2, 40, "R"), (3, 42, "r"), (-1, 43, "R"), (-26, 44, "r")]
SPRAY_HOLD = [(-6, 41, "r"), (-10, 43, "r"), (-16, 45, "R"), (-21, 46, "r"), (-26, 47, "R"),
              (-29, 45, "r"), (-13, 47, "r"), (-3, 44, "R"), (-31, 47, "r"), (-19, 42, "r")]


def spray(g, deg, pts):
    for da, r, ch in pts:
        x, y = tip(deg + da, r)
        if y < FLOOR:          # na podłodze leży tylko plama
            put(g, x, y, ch)


def gore_hit(g, deg):
    spray(g, deg, SPRAY_HIT)


def gore_hold(g, deg, drops=True):
    spray(g, deg, SPRAY_HOLD)
    stain_blade(g, deg)
    if drops:
        puddle(g, 1)


def stain_blade(g, deg):
    for a in range(-6, 7, 2):
        x, y = tip(deg + a, 37)
        x, y = int(round(x)), int(round(y))
        for yy in (y, y - 1, y + 1):
            if 0 <= yy < H and g[yy][x] in ("b", "B"):
                g[yy][x] = "D" if a % 4 else "r"
                break


def puddle(g, size):
    c = OX + PX
    xs = {1: range(c - 2, c + 4), 2: range(c - 4, c + 6)}[size]
    for x in xs:
        put(g, x, FLOOR, "r" if (x - c) % 3 else "D", over=True)
    if size == 2:
        for x in range(c - 2, c + 3):
            put(g, x, FLOOR - 1, "D" if x % 2 else "r")


def rows(g):
    return ["".join(r) for r in g]


def write(id_, anim, fps, loop, frames, durations, title, note, hit=None, gore=None):
    d = {"id": id_, "character": "pendulum", "animation": anim,
         "out": f"assets/anim/pendulum/{id_}.png", "fps": fps, "loop": loop, "durations": durations}
    if hit is not None:
        d["hit_frame"] = hit
    if gore:
        d["gore"] = gore
    d["title"] = title
    d["note"] = note
    d["frames"] = [rows(f) for f in frames]
    (HERE / f"{id_}.json").write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{id_}: {len(frames)} klatek {W}×{H}")


# ---------- swing (pętla bezczynna) ----------
SWING = [0, 17, 28, 30, 17, 0, -17, -28, -30, -17]
SWING_D = [1, 2, 2, 3, 2, 1, 2, 2, 3, 2]
write("pendulum_swing", "swing", 10, True, [pose(a) for a in SWING], SWING_D, "Swing",
      "Spokojne wahnięcie ±30° wokół osi (16, 9); w skrajnych punktach ostrze zwalnia (dłuższe klatki), mocowanie stoi.")

# ---------- strike (akcja) ----------
# 0 spoczynek · 1–2 zamach w lewo · 3 cięcie przez środek ze smugą · 4 uderzenie · 5 przytrzymanie · 6–7 powrót
STRIKE = [0, -22, -42, 6, 18, 26, 12, 0]
STRIKE_D = [2, 2, 3, 1, 2, 4, 3, 3]
HIT = 4


def strike(full):
    out = []
    for i, a in enumerate(STRIKE):
        g = pose(a)
        if i == 3:
            smear(g, -36, a - 4)
        if full:
            if i == HIT:
                gore_hit(g, a)
            elif i == 5:
                gore_hold(g, a)
            elif i == 6:
                stain_blade(g, a)
                puddle(g, 2)
            elif i == 7:
                puddle(g, 2)
        out.append(g)
    return out


NOTE = "Klatki 1 spoczynek, 2–3 zamach w lewo, 4 cięcie przez środek ze smugą, 5 uderzenie, 6 przytrzymanie, 7–8 powrót."
write("pendulum_strike", "strike", 12, False, strike(True), STRIKE_D, "Strike",
      NOTE + " Rozprysk w 5–6, plama zostaje na podłodze.", hit=HIT, gore="full")
write("pendulum_strike_reduced", "strike_reduced", 12, False, strike(False), STRIKE_D, "Strike (reduced)",
      NOTE + " Krew ograniczona: ten sam ruch i czasy, bez rozprysku i plamy.", hit=HIT, gore="reduced")
