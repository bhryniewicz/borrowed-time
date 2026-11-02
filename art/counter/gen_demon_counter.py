"""Demon za Ladą – wariant B (kozi demon), 74×80, 4 stany.

Decyzja autora 2026-11-02: wariant B zastępuje A (Q-069, zasada 12 – bez znaków Piły).
Spójny z portretem `art/src/demon_portrait.json`: długa kozia twarz flesh-dark z cieniem
scab, proste żelazne rogi ash-light/panel z pierścieniami, puste oczodoły void, z których
sypie się piasek bone-shade, bródka scab, płaszcz void-2 z wysokim kołnierzem i zapinką.
Światło z lewej-góry (lewa krawędź jaśniejsza, prawa w ditherze).

Stany: centre / left / right (rysy twarzy przesunięte o 2 px – zwrot głowy, piasek
znosi w tę stronę) / pleased (oczodoły zmrużone, szeroki uśmiech z kłami, więcej piasku).

Wynik: art/src/demon_counter_<stan>.json (siatki) → grid_to_png → PNG w
docs/grafika/assets/Characters/demon-counter-<stan>.png (kopia systemu designu;
w grze od M4).
Użycie: python3 art/counter/gen_demon_counter.py
"""
from __future__ import annotations

import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
W, H = 74, 80
LEGEND = {".": None, "V": "void", "v": "void-2", "A": "panel", "a": "ash-light",
          "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark",
          "D": "scab"}


def blank():
    return [["."] * W for _ in range(H)]


def put(g, x, y, c):
    if 0 <= x < W and 0 <= y < H:
        g[y][x] = c


def rect(g, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(g, x, y, c)


def outline(g):
    """Obrys 1 px void wokół wszystkich nieprzezroczystych pikseli."""
    add = []
    for y in range(H):
        for x in range(W):
            if g[y][x] != ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and g[ny][nx] not in (".", "V"):
                    add.append((x, y))
                    break
    for x, y in add:
        g[y][x] = "V"


# ---- części ----

def cloak(g):
    """Płaszcz void-2: ramiona od y 56, lewa krawędź ash-light/panel, prawa w ditherze void."""
    for y in range(56, H):
        t = min(1.0, (y - 56) / 8)
        half = int(20 + t * 16)
        x0, x1 = 37 - half, 36 + half
        for x in range(x0, x1 + 1):
            put(g, x, y, "v")
        put(g, x0, y, "a")
        put(g, x0 + 1, y, "A")
        for x in range(x1 - 3, x1 + 1):
            if (x + y) % 2 == 0:
                put(g, x, y, "V")
    # fałdy (ukośne): światło panel z lewej, cień void z prawej
    for i in range(18):
        put(g, 12 + i // 2, 62 + i, "A")
        put(g, 61 - i // 2, 62 + i, "V")
    # połowy płaszcza schodzą się pod zapinką – szew void
    for y in range(66, H):
        put(g, 37, y, "V")


def collar(g):
    """Wysoki, sztywny kołnierz void-2 po bokach szyi (ostre końce), podszewka void."""
    for side in (0, 1):
        for y in range(40, 60):
            w = min(7, 1 + (y - 40) // 3)
            xs = range(24 - w, 25) if side == 0 else range(49, 50 + w)
            for x in xs:
                put(g, x, y, "v")
            if side == 0:
                put(g, 24 - w, y, "A")  # bevel z lewej (światło)
            elif y % 2 == 0:
                put(g, 49 + w, y, "V")
    rect(g, 25, 54, 48, 58, "V")  # cień pod brodą
    # zapinka: bone-shade z flesh w środku (jak na portrecie)
    rect(g, 33, 60, 40, 64, "b")
    rect(g, 35, 61, 38, 63, "F")
    put(g, 33, 60, "B")
    put(g, 34, 60, "B")
    for x in range(33, 41):
        put(g, x, 65, "V")
    for y in range(60, 65):
        put(g, 41, y, "V")


def horns(g):
    """Proste żelazne rogi: od skroni w górę i lekko na zewnątrz, pierścienie void.
    Lewy w świetle (ash-light → panel), prawy w cieniu (panel → void-2)."""
    for i in range(20):
        y = 21 - i
        x = 24 - i // 3          # lewy: przesuwa się na zewnątrz co 3 wiersze
        w = 4 if i < 12 else (3 if i < 17 else 2)
        cols_l = ["a", "a", "A", "v"][:w] if w == 4 else (["a", "A", "v"] if w == 3 else ["a", "A"])
        cols_r = ["a", "A", "A", "v"][:w] if w == 4 else (["a", "A", "v"] if w == 3 else ["A", "v"])
        for dx in range(w):
            put(g, x + dx, y, cols_l[dx])
        mx = 73 - x              # prawy (lustrzany), w cieniu – lewa ścianka nadal jaśniejsza
        for dx in range(w):
            put(g, mx - w + 1 + dx, y, cols_r[dx])
        if i in (5, 10, 15):     # pierścienie
            for dx in range(w):
                put(g, x + dx, y, "V" if dx else "A")
                put(g, mx - w + 1 + dx, y, "V" if dx else "v")
    # czubki
    put(g, 18, 1, "a")
    put(g, 55, 1, "A")


def ears(g):
    """Kozie uszy poziomo na boki (flesh-dark, spód scab)."""
    for i in range(8):
        x = 23 - i
        mx = 50 + i
        top = 23 if i < 6 else 24
        bot = 26 if i < 3 else 25
        for y in range(top, bot + 1):
            put(g, x, y, "F" if y == top else ("D" if y == bot else "f"))
            put(g, mx, y, "f" if y == top else "D")


def head(g):
    """Długa kozia twarz: szeroka na czole, zwęża się w pysk do y 52."""
    for y in range(13, 53):
        if y == 13:
            x0, x1 = 28, 45
        elif y == 14:
            x0, x1 = 26, 47
        elif y < 30:
            x0, x1 = 24, 49
        else:
            k = (y - 30) // 3      # zwężenie schodkami (pysk)
            x0, x1 = 24 + k, 49 - k
        for x in range(x0, x1 + 1):
            put(g, x, y, "f")
        # światło z lewej: flesh przy lewej krawędzi
        put(g, x0, y, "F")
        put(g, x0 + 1, y, "F" if y < 40 else "f")
        if y < 30:
            put(g, x0 + 2, y, "F")
        # cień z prawej: scab z ditherem
        for x in range(x1 - 3, x1 + 1):
            if x == x1 or (x + y) % 2 == 0:
                put(g, x, y, "D")
    # blik na czole (bone-shade)
    for x in range(28, 32):
        put(g, x, 15, "b")
    put(g, 27, 16, "b")
    # grzbiet nosa (jaśniejszy pas flesh) od czoła do pyska
    for y in range(31, 44):
        put(g, 35, y, "F")


def sand(g, x, y, c):
    """Ziarno piasku tylko na twarzy (nie wychodzi poza obrys głowy)."""
    if 0 <= x < W and 0 <= y < H and g[y][x] in ("f", "F", "D"):
        g[y][x] = c


def face(g, look: int, pleased: bool):
    s = look * 2
    # ciężki łuk brwiowy scab nad oczodołami
    for i in range(9):
        put(g, 26 + i + s, 22 + (1 if i in (0, 8) else 0), "D")
        put(g, 47 - i + s, 22 + (1 if i in (0, 8) else 0), "D")
    sockets = (30, 43)
    for cx in sockets:
        cx += s
        if pleased:
            # zmrużone: wąska szczelina łukiem w górę
            for i, dy in enumerate((1, 0, 0, 0, 0, 0, 1)):
                put(g, cx - 3 + i, 26 + dy, "V")
                put(g, cx - 3 + i, 27 + dy, "V")
            put(g, cx - 3, 26, "D")
            put(g, cx + 3, 26, "D")
        else:
            rect(g, cx - 3, 24, cx + 3, 29, "V")
            for x in (cx - 3, cx + 3):   # ścięte rogi oczodołu
                put(g, x, 24, "D")
                put(g, x, 29, "D")
            put(g, cx - 2, 24, "D")
            # w głębi: grudka piasku
            put(g, cx + look, 28, "b")
        # piasek sypie się z oczodołu – kolumna ziaren bone-shade, znoszona w stronę spojrzenia
        y0 = 29 if pleased else 30
        n = 14 if pleased else 11
        for j in range(n):
            y = y0 + j
            dx = (j // 5) * look
            if j % 2 == 0 or j < 3:
                sand(g, cx + dx, y, "b")
            if j in (1, 4, 8):
                sand(g, cx + dx - 1, y, "b")
            if j in (6, 10):
                sand(g, cx + dx + 1, y, "F")
    # nozdrza (pysk)
    put(g, 34 + s, 44, "V")
    put(g, 35 + s, 45, "V")
    put(g, 39 + s, 44, "V")
    put(g, 38 + s, 45, "V")
    # usta
    if pleased:
        y0 = 48
        for x in range(29 + s, 45 + s):
            put(g, x, y0, "V")
            put(g, x, y0 + 1, "V")
        put(g, 28 + s, y0 - 1, "V")
        put(g, 45 + s, y0 - 1, "V")
        for x in (31, 34, 39, 42):
            put(g, x + s, y0, "B")
        for x in (32, 41):          # dwa długie kły
            put(g, x + s, y0, "B")
            put(g, x + s, y0 + 1, "B")
            put(g, x + s, y0 + 2, "b")
    else:
        y0 = 48
        for x in range(31 + s, 43 + s):
            put(g, x, y0, "V")
        put(g, 30 + s, y0 - 1, "V")
        put(g, 43 + s, y0 - 1, "V")
        for x in (33, 40):          # kły
            put(g, x + s, y0 + 1, "B")
            put(g, x + s, y0 + 2, "b")


def beard(g, look: int):
    """Kozia bródka scab spod pyska, zwęża się do szpica nad zapinką."""
    s = look
    for j, (x0, x1) in enumerate([(32, 41), (32, 41), (33, 40), (33, 40), (34, 39),
                                  (34, 39), (35, 38), (35, 38), (36, 37), (36, 37)]):
        y = 51 + j
        for x in range(x0 + s, x1 + 1 + s):
            put(g, x, y, "f" if x < (x0 + x1) // 2 + s else "D")
        put(g, x0 + s, y, "F")       # światło z lewej
        if j % 3 == 1:
            put(g, (x0 + x1) // 2 + s, y, "V")  # pasma
    put(g, 36 + s, 61, "D")


def build(state: str):
    g = blank()
    cloak(g)
    collar(g)
    horns(g)
    ears(g)
    head(g)
    look = {"centre": 0, "left": -1, "right": 1, "pleased": 0}[state]
    face(g, look, state == "pleased")
    beard(g, look)
    outline(g)
    return ["".join(r) for r in g]


def main():
    for state in ("centre", "left", "right", "pleased"):
        src = {
            "id": f"demon_counter_{state}",
            "out": f"docs/grafika/assets/Characters/demon-counter-{state}.png",
            "note": "Wariant B (kozi demon, decyzja autora 2026-11-02) za Ladą; generator art/counter/gen_demon_counter.py",
            "legend": LEGEND,
            "frames": [build(state)],
        }
        p = ROOT / f"art/src/demon_counter_{state}.json"
        p.write_text(json.dumps(src, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
        subprocess.run(["python3", str(ROOT / "tools/art/grid_to_png.py"), str(p), "--preview", "6"],
                       check=True, cwd=ROOT)


if __name__ == "__main__":
    main()
