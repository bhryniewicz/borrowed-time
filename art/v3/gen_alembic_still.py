#!/usr/bin/env python3
"""Małe alembiki w komorach i druk szans ekranu Alembiku (uwagi autora 22.12.2026 – ROBOCZE, proceduralnie).

Wynik:
  assets/sprites/v3/alembic_room/alembic-still.png       – siatka klatek 48×46 px (gra: ×4, Nearest, tokeny palety,
      obrys `void`); 4 kolumny = klatki bąbelków, wiersze: 0 pusta kolba, 1…LEVELS poziom płynu (= postęp),
      LEVELS+1 gotowa, LEVELS+2 zamknięta (zgaszona),
  assets/sprites/v3/alembic_room/alembic-still-chain.png – połowa łańcucha zamkniętej komory, 33×9 px (×4; prawa = odbicie),
  assets/sprites/v3/alembic_room/alembic-still-glow.png  – poświata kolby (blend ADD) schodkami po 8 px jak malowane tło,
  assets/ui/form/form_odds.png                           – druk szans 1354×156: papier, pasek i wyrwane brzegi jak
      druki zleceń (gen_level_orders.py); teksty i ikony rysuje gra.
Użycie: python3 art/v3/gen_alembic_still.py
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ROOM = ROOT / "assets/sprites/v3/alembic_room"
W, H = 48, 46
LEVELS = 20
FRAMES = 4
C = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
     if t["value"].startswith("#")}
# kolba: środek i promień bańki; szyja; rurka do odbieralnika
BX, BY, R = 18.5, 26.5, 12.5
VIAL = (35, 26, 42, 38)  # x0, y0, x1, y1 (bez x1, y1)
# zgaszona wersja (zamknięta komora): każdy token o stopień ciemniej
DIM = {"bone": "ash-light", "bone-shade": "panel", "ash-light": "panel", "panel": "wall-seam", "wall-seam": "void-2",
       "void-2": "iron-shadow", "void": "void-deep", "flesh-dark": "panel", "scab": "scab-deep"}


class Pic:
    def __init__(self):
        self.p = {}

    def dot(self, x, y, name):
        if 0 <= x < W and 0 <= y < H:
            self.p[(x, y)] = name

    def rect(self, x0, y0, x1, y1, name):
        for y in range(y0, y1):
            for x in range(x0, x1):
                self.dot(x, y, name)

    def outline(self):
        for x, y in list(self.p):
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in self.p:
                    self.dot(x + dx, y + dy, "void")
        return self


def in_bulb(x, y, r=R):
    return (x - BX) ** 2 + (y - BY) ** 2 <= r * r


def bulb_cells():
    return [(x, y) for y in range(H) for x in range(W) if in_bulb(x, y)]


BULB = bulb_cells()
INNER = [(x, y) for x, y in BULB if in_bulb(x, y, R - 1.6) and y < BY + R - 2.4]  # płaskie dno
TOP, BOTTOM = min(y for _, y in INNER), max(y for _, y in INNER)


def tube():
    """Oś rurki: z szyi w prawo, łukiem w dół do odbieralnika (kolejne komórki)."""
    pts = [(x, 9) for x in range(22, 32)]
    for k in range(13):
        a = -math.pi / 2 + math.pi / 2 * k / 12
        pts.append((round(31 + 7 * math.cos(a)), round(16 + 7 * math.sin(a))))
    pts += [(38, y) for y in range(16, 24)]
    return list(dict.fromkeys(pts))


def metal(pic):
    """Żelazna podstawa: płyta, trzy nogi i kosz, w którym siedzi bańka."""
    pic.rect(4, 41, 44, 44, "panel")
    pic.rect(4, 41, 44, 42, "ash-light")
    pic.rect(4, 43, 44, 44, "wall-seam")
    for x in (6, 41):
        pic.rect(x, 42, x + 1, 43, "flesh-dark")
    for x0, x1 in ((7, 5), (30, 32)):  # nogi kosza
        for y in range(32, 41):
            x = round(x0 + (x1 - x0) * (y - 32) / 8)
            pic.dot(x, y, "ash-light")
            pic.dot(x + 1, y, "panel")
    for y in range(37, 41):  # palnik pod bańką
        half = 2 + (y - 37)
        pic.rect(round(BX) - half, y, round(BX) + half + 1, y + 1, "wall-seam")
        pic.dot(round(BX) - half, y, "panel")
    pic.rect(33, 39, 44, 41, "panel")  # stołek odbieralnika
    pic.rect(33, 39, 44, 40, "ash-light")


def draw(level, frame, ready=False, locked=False):
    lit = level > 0
    p = Pic()
    metal(p)
    # rurka: 3 px, blik u góry
    axis = tube()
    for x, y in axis:
        for dx, dy in ((0, 0), (0, 1), (1, 0), (1, 1), (-1, 0), (0, -1)):
            p.dot(x + dx, y + dy, "panel")
    for x, y in axis:
        p.dot(x, y, "grace" if ready else ("wall-seam" if not lit else "grace-dark"))
        if y <= 10:
            p.dot(x, y - 1, "ash-light")
        else:
            p.dot(x - 1, y, "ash-light")
    # szyja i kryza
    for y in range(5, 17):
        half = 3 if y < 14 else 3 + (y - 13)
        for x in range(round(BX) - half, round(BX) + half + 1):
            p.dot(x, y, "void-2")
        p.dot(round(BX) - half, y, "ash-light")
        p.dot(round(BX) + half, y, "panel")
    p.rect(13, 3, 24, 6, "panel")
    p.rect(13, 3, 24, 4, "ash-light")
    p.rect(14, 3, 17, 4, "bone-shade")
    p.rect(13, 5, 24, 6, "wall-seam")
    # bańka: szkło
    for x, y in BULB:
        ang = (x - BX) + (y - BY)
        p.dot(x, y, "ash-light" if ang < 4 else "panel")
    for x, y in INNER:
        rim = not in_bulb(x + 2, y + 2, R - 2.6) and (x - BX) + (y - BY) > 4  # odbite światło na dolnym brzegu
        p.dot(x, y, "wall-seam" if rim else "void-2")
    for y in range(12, 17):  # szyja otwiera się do bańki
        p.rect(round(BX) - 2, y, round(BX) + 3, y + 1, "void-2")
    # płyn
    if lit:
        rows = BOTTOM - TOP + 1
        full = rows - 3
        n = full if ready else max(2, round(full * level / LEVELS))
        surf = BOTTOM - n + 1
        for x, y in INNER:
            wave = 0 if n < 3 else (1 if (x + frame * 2) % 8 < 3 else 0)
            if y < surf + wave:
                continue
            c = "grace"  # cień płynu: sierp z prawej u dołu, na granicy dither
            if y > surf + 1 + wave:
                if not in_bulb(x + 3, y + 3, R + 0.6 if ready else R - 0.4):
                    c = "grace-dark"
                elif not in_bulb(x + 4, y + 4, R + 0.6 if ready else R - 0.4) and (x + y) % 2 == 0:
                    c = "grace-dark"
            if y == surf + wave:
                c = "bone" if ready else ("bone-shade" if (x + frame) % 5 in (0, 1) else "grace")
            p.dot(x, y, c)
        rng = np.random.default_rng(5)
        for k in range(9 if ready else 6):  # bąbelki idą w górę, w pętli FRAMES
            bx = round(BX) + int(rng.integers(-8, 9))
            span = max(1, n - 2)
            by = BOTTOM - 1 - (int(rng.integers(0, span)) + frame * max(1, span // FRAMES)) % span
            if (bx, by) in INNER and in_bulb(bx, by, R - 2.6) and by > surf:
                p.dot(bx, by, "bone")
                if k % 3 == 0:  # większy bąbel 2×2
                    for dx, dy, c in ((1, 0, "bone-shade"), (0, 1, "bone-shade"), (1, 1, "grace-dark")):
                        if in_bulb(bx + dx, by + dy, R - 2.6):
                            p.dot(bx + dx, by + dy, c)
        if ready or frame % 2 == 0:  # pary w szyi
            for k in range(3):
                p.dot(round(BX) - 1 + (k + frame) % 3, 13 - 3 * k, "grace" if ready else "grace-dark")
        p.rect(round(BX) - 1, 38, round(BX) + 2, 39, "grace")  # płomień palnika
        p.dot(round(BX) + (frame % 2), 37 if False else 38, "bone")
    # blik szkła
    for x, y in ((10, 21), (10, 22), (11, 20), (11, 19), (12, 18), (9, 24), (9, 25)):
        p.dot(x, y, "bone" if ready else "bone-shade")
    # odbieralnik
    x0, y0, x1, y1 = VIAL
    p.rect(x0, y0, x1, y1, "void-2")
    p.rect(x0, y0, x0 + 1, y1, "ash-light")
    p.rect(x1 - 1, y0, x1, y1, "panel")
    p.rect(x0, y1 - 1, x1, y1, "panel")
    p.rect(x0 - 1, y0 - 3, x1 + 1, y0, "panel")
    p.rect(x0 - 1, y0 - 3, x1 + 1, y0 - 2, "ash-light")
    if lit:
        deep = y1 - y0 - 2
        v = deep if ready else round((deep - 1) * level / LEVELS)
        p.rect(x0 + 1, y1 - 1 - v, x1 - 1, y1 - 1, "grace")
        if v:
            p.rect(x0 + 1, y1 - 1 - v, x1 - 1, y1 - v, "bone" if ready else "bone-shade")
            p.rect(x1 - 2, y1 - v, x1 - 1, y1 - 1, "grace-dark")
        fall = y0 + frame * 3  # kropla z rurki
        if not ready and fall < y1 - 1 - v:
            p.dot(38, fall, "grace")
            p.dot(38, fall + 1, "grace-dark")
    p.outline()
    if locked:
        p.p = {k: DIM.get(n, n) for k, n in p.p.items()}
    return p


def image(pic, w=W, h=H):
    a = np.zeros((h, w, 4), np.uint8)
    for (x, y), n in pic.p.items():
        if 0 <= x < w and 0 <= y < h:
            a[y, x] = C[n] + (255,)
    return Image.fromarray(a, "RGBA")


def stills():
    rows = [dict(level=0)] + [dict(level=k) for k in range(1, LEVELS + 1)] \
        + [dict(level=LEVELS, ready=True), dict(level=0, locked=True)]
    sheet = Image.new("RGBA", (W * FRAMES, H * len(rows)), (0, 0, 0, 0))
    for r, kw in enumerate(rows):
        for f in range(FRAMES):
            sheet.paste(image(draw(frame=f, **kw)), (f * W, r * H))
    sheet.save(ROOM / "alembic-still.png", optimize=True)
    print("alembic-still", sheet.size)


def chain():
    """Połowa łańcucha: od lewej ściany komory (góra) zwisa ku kłódce na środku; ogniwa na przemian płasko i na sztorc."""
    p = Pic()
    for k in range(6):
        x = k * 6 - 1
        y = round(1 + 5 * (1 - (1 - (x + 3) / 33) ** 2))
        p.rect(x + 1, y, x + 5, y + 1, "ash-light")  # oczko płasko
        p.rect(x + 1, y + 3, x + 5, y + 4, "panel")
        p.rect(x, y + 1, x + 1, y + 3, "ash-light")
        p.rect(x + 5, y + 1, x + 6, y + 3, "panel")
        p.rect(x + 4, y + 1, x + 8, y + 2, "flesh-dark")  # łączące, na sztorc
        p.rect(x + 4, y + 2, x + 8, y + 3, "ash-light")
    p.outline()
    image(p, 33, 11).save(ROOM / "alembic-still-chain.png", optimize=True)


def glow():
    """Poświata wokół bańki: krąg światła `grace`, schodki po 8 px i kilka progów jasności."""
    n, cell = 60, 8
    yy, xx = np.mgrid[0:n, 0:n] + 0.5
    d = np.hypot(xx - n / 2, (yy - n / 2) * 1.05) / (n / 2)
    v = np.clip(1 - d, 0, 1) ** 1.7
    v = v * (0.92 + 0.16 * np.random.default_rng(3).random((n, n)))
    v = np.round(v * 22) / 22
    rgb = (np.array(C["grace"])[None, None] * v[..., None]).clip(0, 255).astype(np.uint8)
    Image.fromarray(rgb).resize((n * cell, n * cell), Image.NEAREST).save(ROOM / "alembic-still-glow.png", optimize=True)


SHEET = (1354, 156)


def odds():
    import gen_level_orders as lo
    import gen_work_form as wf

    w, h = SHEET
    old, wf.XM = wf.XM, 22

    class Strip(wf.Form):
        TOP = BOT = -14  # bez perforacji – brzegi wyrywa torn_ends

        def __init__(self):
            super().__init__(w, 233, False)
            self.HT, self.HB = h, -60

    img = Strip().paper(h)
    wf.XM = old
    img = lo.torn_ends(img, 7)
    img.save(ROOT / "assets/ui/form/form_odds.png", optimize=True)
    print("form_odds", img.size)


if __name__ == "__main__":
    stills()
    chain()
    glow()
    odds()
