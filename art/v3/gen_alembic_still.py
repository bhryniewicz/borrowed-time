#!/usr/bin/env python3
"""Małe alembiki w komorach i druk szans ekranu Alembiku (uwagi autora 22.12.2026 – ROBOCZE, proceduralnie).

Wynik:
  assets/sprites/v3/alembic_room/alembic-still.png       – siatka klatek 96×92 px (gra: ×2, Nearest, tokeny palety,
      obrys `void`); 4 kolumny = klatki bąbelków, wiersze: 0 pusta kolba, 1…LEVELS poziom płynu (= postęp),
      LEVELS+1 gotowa,
  assets/sprites/v3/alembic_room/alembic-still-glow.png  – poświata kolby (blend ADD) schodkami po 8 px jak malowane tło,
  assets/ui/form/form_recipe.png                         – druk szans 376×384: papier, pasek i wyrwane brzegi jak
      druki zleceń (gen_level_orders.py); teksty i ikony rysuje gra.
Użycie: python3 art/v3/gen_alembic_still.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ROOM = ROOT / "assets/sprites/v3/alembic_room"
W, H = 96, 92
LEVELS = 36
FRAMES = 4
C = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
     if t["value"].startswith("#")}
Y, X = np.mgrid[0:H, 0:W].astype(float)
BAYER = np.tile(np.array([[0.25, 0.75], [0.75, 0.25]]), (H // 2, W // 2))  # szachownica – jeden wąski pas przejścia
IRON = ["void", "wall-seam", "panel", "ash-light", "flesh-dark", "bone-shade"]
GLASS = ["wall-seam", "panel", "ash-light", "flesh-dark", "bone-shade"]
GREEN = ["void-2", "grace-dark", "grace"]
BX, BY, R = 37.0, 54.0, 25.5  # bańka
NX = 37.0  # oś szyi
VX, VY = 76.0, 66.0  # odbieralnik (oś, środek brzuśca)


def grown(m, n=1):
    for _ in range(n):
        m = m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1)
    return m


def shrunk(m, n=1):
    return ~grown(~m, n)


def disc(cx, cy, r, ry=None):
    return ((X - cx) / r) ** 2 + ((Y - cy) / (ry or r)) ** 2 <= 1


def box(x0, y0, x1, y1):
    return (X >= x0) & (X < x1) & (Y >= y0) & (Y < y1)


class Pic:
    def __init__(self):
        self.rgb = np.zeros((H, W, 3), np.uint8)
        self.on = np.zeros((H, W), bool)

    def fill(self, m, name):
        self.rgb[m] = C[name]
        self.on |= m

    def ramp(self, m, names, v, dither=0.22):
        """Odcień z rampy wg jasności v 0…1; wąski pas ditheru na granicy odcieni."""
        k = np.clip(v, 0, 0.999) * (len(names) - 1)
        i = np.floor(k)
        f = np.clip((k - i - 0.5) / dither + 0.5, 0, 1)
        i = np.clip(i + (f > BAYER), 0, len(names) - 1).astype(int)
        for n, name in enumerate(names):
            self.fill(m & (i == n), name)

    def image(self):
        edge = grown(self.on) & ~self.on
        self.fill(edge, "void")
        return Image.fromarray(np.dstack([self.rgb, self.on * np.uint8(255)]), "RGBA")


def flask_mask():
    """Bańka, szyja z łagodnym przejściem."""
    half = np.where(Y < 26, 6.5, 6.5 + 0.10 * np.clip(Y - 26, 0, None) ** 1.9)
    return disc(BX, BY, R) | ((np.abs(X - NX) <= half) & (Y >= 9) & (Y < 33))


def vial_mask():
    return disc(VX, VY, 9.6, 9.6) | (box(VX - 4, 48, VX + 5, 60)) | (box(VX - 7, 70, VX + 8, 76) & disc(VX, VY, 11))


def tube_dist():
    """Odległość od osi rurki: z szyi w prawo, lekko w górę, łukiem w dół do odbieralnika; i kierunek światła."""
    pts = [(NX + 6 + t * 18, 18 - 3.0 * np.sin(t * 1.4)) for t in np.linspace(0, 1, 30)]
    x0, y0 = pts[-1]
    ang = np.linspace(-np.pi / 2, 0, 50)
    pts += [(x0 + (VX - x0) * np.cos(a), y0 + 20 + 20 * np.sin(a)) for a in ang]
    pts += [(VX, y) for y in np.linspace(y0 + 20, 47, 20)]
    p = np.array(pts)
    d2 = (X[..., None] - p[:, 0]) ** 2 + (Y[..., None] - p[:, 1]) ** 2
    k = d2.argmin(-1)
    side = (X - p[k, 0]) + (Y - p[k, 1])  # ujemne = od światła
    return np.sqrt(d2.min(-1)), side, k


FLASK, VIAL = flask_mask(), vial_mask()
F_IN, V_IN = shrunk(FLASK, 2), shrunk(VIAL, 2)
TUBE, TUBE_SIDE, TUBE_K = tube_dist()
B_ROWS = np.where((F_IN & disc(BX, BY, R)).any(1))[0]
TOP, BOTTOM = 36, B_ROWS.max()  # najwyższa powierzchnia płynu, dno


def cylinder(x0, x1):
    """Walec w metalu: jasny pas po lewej, ciemny brzeg z prawej, wąskie światło odbite."""
    u = (X - x0) / max(1.0, x1 - x0)
    return 0.22 + 0.55 * np.exp(-((u - 0.24) / 0.17) ** 2) + 0.14 * np.exp(-((u - 0.92) / 0.07) ** 2)


def stand(p, lit, frame):
    base = box(6, 81, 92, 87)
    p.ramp(base, IRON, 0.62 - (Y - 81) * 0.075 - 0.12 * np.abs(X - 40) / 50)
    p.ramp(box(10, 87, 20, 90) | box(78, 87, 88, 90), IRON, 0.34 - (Y - 87) * 0.08)
    for x in (12, 36, 61, 85):  # nity
        p.fill(box(x, 83, x + 2, 85), "flesh-dark")
        p.fill(box(x, 83, x + 1, 84), "bone-shade")
    for s in (-1, 1):  # nogi kosza: wygięte żelazo
        cx = BX + s * (21.5 + 5.5 * np.clip((Y - 62) / 19, 0, 1) ** 1.6)
        leg = (np.abs(X - cx) <= 1.6) & (Y >= 61) & (Y < 81)
        p.ramp(leg, IRON, 0.52 - 0.13 * (X - cx))
        p.ramp(disc(BX + s * 21.5, 60.5, 2.6), IRON, 0.62 - 0.08 * (X - BX - s * 21.5 + Y - 60.5))
    p.ramp(box(68, 76, 85, 81), IRON, cylinder(68, 85))  # podstawka odbieralnika
    bowl = (np.abs(X - BX) <= 10 - 0.8 * (Y - 78) ** 2 * 0.3) & (Y >= 80) & (Y < 82)
    p.ramp(bowl, IRON, cylinder(BX - 10, BX + 10))
    if lit:  # płomyki palnika pod dnem
        for k, dx in enumerate((-6, 0, 6)):
            h = 2 + (frame + k) % 2
            p.fill(box(BX + dx - 1, 82 - 1 - h, BX + dx + 2, 81), "grace-dark")
            p.fill(box(BX + dx, 82 - h, BX + dx + 1, 81), "grace")


def glass_body(p, m, inner, cx, cy, r):
    """Szkło: ściana grubości 2 px jaśniejsza od światła, wnętrze ciemne z sierpem odbicia u dołu po prawej."""
    light = np.clip(0.52 - 0.60 * ((X - cx) + (Y - cy)) / (2 * r), 0, 1)
    p.ramp(m & ~inner, GLASS, light * 0.80)
    d = np.hypot(X - cx, Y - cy) / r
    back = np.clip((d - 0.52) * 1.7, 0, 1) * np.clip(((X - cx) + (Y - cy)) / r * 0.75, 0, 1)
    p.ramp(inner, ["void", "void-2", "wall-seam", "panel"], 0.10 + 0.95 * back)


def shine(p, lit):
    """Refleksy na szkle – rysowane na wierzchu, także na płynie."""
    ang = np.degrees(np.arctan2(Y - BY, X - BX))
    d = np.hypot(X - BX, Y - BY)
    arc = (d > R - 6.2) & (d < R - 3.4) & (ang > -176) & (ang < -132)
    p.fill(arc, "bone" if lit else "bone-shade")
    p.fill((d > R - 5.6) & (d < R - 3.8) & (ang > -128) & (ang < -120), "bone-shade")
    p.fill((d > R - 5.6) & (d < R - 3.8) & (ang > 172) & (ang < 180), "bone-shade")
    low = (d > R - 4.6) & (d < R - 3.4) & (ang > 22) & (ang < 58)
    p.fill(low, "ash-light")
    p.fill(box(NX - 4, 13, NX - 3, 29), "bone-shade")
    p.fill(box(NX - 4, 15, NX - 2, 21), "bone-shade")
    p.fill(box(NX + 4, 14, NX + 5, 26), "ash-light")
    dv = np.hypot(X - VX, Y - VY)
    av = np.degrees(np.arctan2(Y - VY, X - VX))
    p.fill((dv > 5.2) & (dv < 7.2) & (av > -178) & (av < -128), "bone-shade")
    p.fill(box(VX - 2, 53, VX - 1, 58), "bone-shade")


def liquid(p, inner, cx, cy, r, surf, ready, frame, waves):
    """Płyn: owal powierzchni z jasnym brzegiem, pod nim zieleń ciemniejąca ku prawej i dołowi."""
    ripple = np.where((X + frame * 6) % 24 < 12, 0, 1) if waves else 0
    body = inner & (Y >= surf + ripple)
    row = inner[int(min(H - 1, max(0, surf)))]
    if not row.any():
        return
    d = np.hypot(X - cx, Y - cy) / r
    v = 0.90 - 0.42 * np.clip(((X - cx) * 0.8 + (Y - cy)) / r, 0, 1) ** 1.3 - 0.25 * np.clip((d - 0.72) * 3, 0, 1) * ((X - cx) + (Y - cy) > 0)
    if ready:
        v = v + 0.14
    p.ramp(body, GREEN, np.clip(v, 0.42, 1), 0.16)
    xs = np.where(row)[0]
    ox, hw = (xs[0] + xs[-1]) / 2, (xs[-1] - xs[0]) / 2 + 0.6
    hh = min(3.4, hw * 0.20)
    top = inner & (((X - ox) / hw) ** 2 + ((Y - surf - ripple) / hh) ** 2 <= 1)
    rim = top & ~shrunk(top)
    p.fill(grown(top) & body, "grace-dark")  # cień pod brzegiem powierzchni
    p.fill(top, "bone-shade" if ready else "grace")
    p.fill(rim & (Y > surf + ripple), "bone" if ready else "bone-shade")
    p.fill(rim & (Y <= surf + ripple), "grace-dark" if not ready else "bone")


def bubbles(p, surf, ready, frame):
    rng = np.random.default_rng(11)
    depth = BOTTOM - surf - 6
    for k in range(15 if ready else 11):  # idą w górę, w pętli FRAMES
        bx, phase, big = BX + rng.integers(-17, 18), rng.random(), rng.random()
        if depth < 3:
            continue
        lift = (phase + frame / FRAMES) % 1.0
        by = BOTTOM - 2 - lift * depth
        bx = round(bx + (1 if int(lift * 8) % 2 else 0))
        r = 2.4 if big > 0.72 else (1.5 if big > 0.4 else 0.6)
        if np.hypot(bx - BX, by - BY) + r > R - 4.5 or by - r < surf + 4:
            continue
        by = round(by)
        m = disc(bx, by, r)
        p.fill(m, "bone-shade" if r < 1 else "grace")
        if r > 1:
            ring = m & ~shrunk(m)
            p.fill(ring, "bone-shade")
            p.fill(box(bx - 1, by - 1, bx, by), "bone")


def draw(level=0, frame=0, ready=False):
    lit = level > 0
    p = Pic()
    stand(p, lit, frame)
    # rurka: szklana, w środku płynie destylat
    pipe = TUBE <= 3.1
    p.ramp(pipe, GLASS, np.clip(0.44 - 0.11 * TUBE_SIDE, 0, 0.82))
    core = TUBE <= 1.1
    if lit:
        p.fill(core, "grace-dark")
        p.fill(core & ((TUBE_K - frame * 6) % 24 < (15 if ready else 8)), "grace")
    else:
        p.fill(core, "void")
    glass_body(p, VIAL, V_IN, VX, VY, 9.6)
    if lit:
        full = 14.0
        v = full if ready else 1 + (full - 2) * level / LEVELS
        liquid(p, V_IN, VX, VY, 9.6, round(VY + 8 - v), ready, frame, False)
        fall = 50 + frame * 4  # kropla
        if not ready and fall + 2 < VY + 7 - v:
            p.fill(box(VX - 1, fall, VX + 1, fall + 2), "grace")
            p.fill(box(VX - 1, fall - 2, VX, fall), "grace-dark")
    p.ramp(box(VX - 7, 44, VX + 8, 50), IRON, cylinder(VX - 7, VX + 8) + 0.04)  # okucie odbieralnika
    p.ramp(box(VX - 7, 44, VX + 8, 45), IRON, cylinder(VX - 7, VX + 8) + 0.22)
    p.fill(box(VX - 7, 47, VX + 8, 48), "wall-seam")
    glass_body(p, FLASK, F_IN, BX, BY, R)
    if lit:
        surf = TOP if ready else round(BOTTOM - 3 - (BOTTOM - 3 - TOP - 2) * level / LEVELS)
        liquid(p, F_IN & (Y > 30), BX, BY, R, surf, ready, frame, True)
        bubbles(p, surf, ready, frame)
        for k in range(4 if ready else 3):  # opary w szyi
            y = 31 - (k * 6 + frame * 2) % 20
            x = NX + (-2, 1, -1, 2)[(k + frame) % 4]
            p.fill(box(x, y, x + 2, y + 2) & F_IN, "grace" if ready else "grace-dark")
    p.ramp(box(NX + 5, 13, NX + 10, 23), IRON, 0.62 - 0.05 * (Y - 13))  # okucie rurki przy szyi
    p.ramp(box(NX - 10, 4, NX + 11, 9) | box(NX - 8, 9, NX + 9, 11), IRON, cylinder(NX - 10, NX + 11) + 0.05)
    p.ramp(box(NX - 10, 4, NX + 11, 5), IRON, cylinder(NX - 10, NX + 11) + 0.25)
    p.fill(box(NX - 8, 9, NX + 9, 10), "wall-seam")
    p.ramp(box(NX - 9, 27, NX + 10, 30), IRON, cylinder(NX - 9, NX + 10))  # obręcz szyi
    shine(p, lit)
    ring = (np.abs(np.hypot((X - BX), (Y - 58.5) * 3.2) - 23.5) < 1.8) & (Y > 60)  # obręcz kosza przed bańką
    p.ramp(ring, IRON, cylinder(BX - 24, BX + 24))
    return p.image()


def stills():
    rows = [dict(level=k) for k in range(LEVELS + 1)] + [dict(level=LEVELS, ready=True)]
    sheet = Image.new("RGBA", (W * FRAMES, H * len(rows)), (0, 0, 0, 0))
    for r, kw in enumerate(rows):
        for f in range(FRAMES):
            sheet.paste(draw(frame=f, **kw), (f * W, r * H))
    sheet.save(ROOM / "alembic-still.png", optimize=True)
    print("alembic-still", sheet.size)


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


SHEET = (376, 384)


def recipe():
    import gen_level_orders as lo
    import gen_work_form as wf

    w, h = SHEET
    old, wf.XM = wf.XM, 14  # czerwone linie 8 px bliżej lewej krawędzi (autor 24.12.2026)

    class Slip(wf.Form):
        TOP = BOT = -14  # bez perforacji – brzegi wyrywa torn_ends

        def __init__(self):
            super().__init__(w, 233, False)
            self.HT, self.HB = h, -60

    img = Slip().paper(h)
    wf.XM = old
    lo.torn_ends(img, 9, 0.4).save(ROOT / "assets/ui/form/form_recipe.png", optimize=True)
    print("form_recipe", img.size)


if __name__ == "__main__":
    stills()
    glow()
    recipe()
