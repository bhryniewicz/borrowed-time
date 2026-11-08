"""M11 – Postacie: import szkiców z systemu designu + grafiki ekranów wyboru postaci, planszy odblokowania
i wyboru Paktu (Grafik, 08.11.2026).

1. Import 1:1 (bez zmian pikseli) z docs/grafika/assets/ (kopia grup Characters/Backgrounds systemu):
   char-<id>.png 128×200 → assets/sprites/characters/char_<id>.png, char-<id>-locked.png → char_<id>_locked.png,
   bg-<id>.png 640×360 → assets/sprites/backgrounds/bg_char_<id>.png (+ bg_char_locked).
2. Warianty krwi ograniczonej (F4, zasada 5): piksele `blood`/`alarm` (krew – zacieki, plamy, kropelki) zastąpione
   najczęstszym sąsiednim kolorem spoza krwi (okno 7×7) – ten sam rozmiar; tylko pliki, w których krew jest:
   Rzeźnik, Pokutnik, Skazaniec (kropelki), tła Rzeźni i celi. Witraż Pokutnika i kamizelka/tapeta Hazardzisty
   to kolor, nie krew – bez wariantu.
3. Miniatury głowy 40×40 (×1 w kafelku 48 px paska CharacterThumbs – makieta 42 px przy skali 0,7, w grze tylko
   skale całkowite) wycięte z portretu i sylwetki: thumb_char_<id>(_locked).png.
4. Siatki (art/src/*.json → tools/art/grid_to_png.py): 8 ikon plusa/minusa 24×24 (Q-205), 3 pieczęcie Paktu 24×24
   (ośmiokąt z kolcami scab + sześciokąt blood + znak Paktu – SVG makiety ScreenPactChoice), strzałka wyboru 9×12
   (SelectArrow ×4), znak pieczęci przycisku 8×8, snop światła planszy 200×360 (`bone-shade` z ditheru – algorytm
   `Rays` makiety ScreenCharacterUnlock, ×3).

Kolory wyłącznie z art/palette.json. Uruchom: python3 art/characters/gen_m11.py
"""
from __future__ import annotations

import json
import shutil
import subprocess
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PALJ = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
PAL = PALJ["colors"]
TOK2L = {v: k for k, v in PALJ["letters"].items()}
SRC_CH = ROOT / "docs/grafika/assets/Characters"
SRC_BG = ROOT / "docs/grafika/assets/Backgrounds"
OUT_CH = ROOT / "assets/sprites/characters"
OUT_BG = ROOT / "assets/sprites/backgrounds"
IDS = ["condemned", "butcher", "penitent", "gambler", "clockmaker"]
REDUCED_CH = ["condemned", "butcher", "penitent"]
REDUCED_BG = ["condemned", "butcher"]


def rgb(tok: str) -> tuple[int, int, int]:
    h = PAL[tok].lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


BLOODY = {rgb("blood"), rgb("alarm")}


# ------------------------------------------------------------------ import + _reduced + miniatury
def import_art() -> list[str]:
    OUT_CH.mkdir(parents=True, exist_ok=True)
    OUT_BG.mkdir(parents=True, exist_ok=True)
    made = []
    for cid in IDS:
        shutil.copyfile(SRC_CH / f"char-{cid}.png", OUT_CH / f"char_{cid}.png")
        shutil.copyfile(SRC_CH / f"char-{cid}-locked.png", OUT_CH / f"char_{cid}_locked.png")
        shutil.copyfile(SRC_BG / f"bg-{cid}.png", OUT_BG / f"bg_char_{cid}.png")
        made += [f"char_{cid}", f"char_{cid}_locked", f"bg_char_{cid}"]
    shutil.copyfile(SRC_BG / "bg-locked.png", OUT_BG / "bg_char_locked.png")
    made.append("bg_char_locked")
    for cid in REDUCED_CH:
        reduce_blood(OUT_CH / f"char_{cid}.png", OUT_CH / f"char_{cid}_reduced.png", scab=cid == "penitent")
    for cid in REDUCED_BG:
        reduce_blood(OUT_BG / f"bg_char_{cid}.png", OUT_BG / f"bg_char_{cid}_reduced.png", scab=cid == "butcher")
    for cid in IDS:
        thumb(OUT_CH / f"char_{cid}.png", OUT_CH / f"thumb_char_{cid}.png")
        thumb(OUT_CH / f"char_{cid}_locked.png", OUT_CH / f"thumb_char_{cid}_locked.png")
    return made


def reduce_blood(src: Path, dst: Path, r: int = 3, scab: bool = False) -> None:
    """scab=True – także zaschnięta krew (zacieki na ścianie Rzeźni, przesiąknięty habit)."""
    bloody = BLOODY | ({rgb("scab")} if scab else set())
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    out = im.copy()
    po = out.load()
    for y in range(h):
        for x in range(w):
            p = px[x, y]
            if p[3] == 0 or p[:3] not in bloody:
                continue
            c: Counter = Counter()
            for yy in range(max(0, y - r), min(h, y + r + 1)):
                for xx in range(max(0, x - r), min(w, x + r + 1)):
                    q = px[xx, yy]
                    if q[3] and q[:3] not in bloody:
                        c[q] += 1
            po[x, y] = c.most_common(1)[0][0] if c else (*rgb("scab"), 255)
    # Q-208: pojedyncze kropki zaschniętej krwi (`scab` z ≤ 1 sąsiadem `scab`) – też zastąpione otoczeniem;
    # `scab` w cieniach i obrysach (ciągłe plamy) zostaje.
    sc = rgb("scab")
    pin = out.copy().load()
    for y in range(h):
        for x in range(w):
            if pin[x, y][3] == 0 or pin[x, y][:3] != sc:
                continue
            k = sum(1 for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (dx or dy) and 0 <= x + dx < w
                    and 0 <= y + dy < h and pin[x + dx, y + dy][:3] == sc)
            if k > 1:
                continue
            c2: Counter = Counter()
            for yy in range(max(0, y - r), min(h, y + r + 1)):
                for xx in range(max(0, x - r), min(w, x + r + 1)):
                    q = pin[xx, yy]
                    if q[3] and q[:3] not in bloody and q[:3] != sc:
                        c2[q] += 1
            if c2:
                po[x, y] = c2.most_common(1)[0][0]
    out.save(dst)


def thumb(src: Path, dst: Path, size: int = 40) -> None:
    """Głowa: górna krawędź bryły (pierwszy wiersz z pikselami), środek poziomy z 24 górnych wierszy."""
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    top = next(y for y in range(h) if any(im.getpixel((x, y))[3] for x in range(w)))
    xs = [x for y in range(top, min(h, top + 24)) for x in range(w) if im.getpixel((x, y))[3]]
    cx = (min(xs) + max(xs)) // 2
    x0 = max(0, min(w - size, cx - size // 2))
    y0 = max(0, top - 2)
    im.crop((x0, y0, x0 + size, y0 + size)).save(dst)


# ------------------------------------------------------------------ siatki (rysowane prymitywami)
class Grid:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.g: list[list[str | None]] = [[None] * w for _ in range(h)]

    def px(self, x: int, y: int, tok: str | None) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.g[y][x] = tok

    def rect(self, x: int, y: int, w: int, h: int, tok: str) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, tok)

    def line(self, x0: int, y0: int, x1: int, y1: int, tok: str) -> None:
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.px(x0, y0, tok)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def disc(self, cx: float, cy: float, r: float, tok: str) -> None:
        for y in range(self.h):
            for x in range(self.w):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.px(x, y, tok)

    def poly(self, pts: list[tuple[float, float]], tok: str) -> None:
        for y in range(self.h):
            for x in range(self.w):
                if inside(x + 0.5, y + 0.5, pts):
                    self.px(x, y, tok)

    def outline(self, tok: str = "void") -> None:
        """Obrys 1 px wokół bryły (zasada 1)."""
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] is not None:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < self.w and 0 <= yy < self.h and self.g[yy][xx] not in (None, tok):
                        add.append((x, y))
                        break
        for x, y in add:
            self.g[y][x] = tok

    def rows(self) -> list[str]:
        return ["".join("." if c is None else TOK2L[c] for c in row) for row in self.g]


def inside(x: float, y: float, pts: list[tuple[float, float]]) -> bool:
    n, c = len(pts), False
    j = n - 1
    for i in range(n):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            c = not c
        j = i
    return c


def write_grid(gid: str, out: str, grids: list[Grid], note: str) -> Path:
    used = sorted({c for gr in grids for row in gr.g for c in row if c})
    legend = {".": None}
    legend.update({TOK2L[t]: t for t in used})
    src = {"id": gid, "out": out, "note": note, "legend": legend, "frames": [gr.rows() for gr in grids]}
    p = ROOT / f"art/src/{gid}.json"
    p.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    return p


# ---- 8 ikon plusa/minusa 24×24 (Q-205; światło z lewej-góry, obrys void)
def cleaver(g: Grid, ox: int = 0, oy: int = 0) -> None:
    g.rect(ox + 4, oy + 4, 12, 9, "ash-light")       # ostrze
    g.rect(ox + 4, oy + 4, 12, 1, "bone")            # blik
    g.rect(ox + 4, oy + 12, 12, 1, "bone-shade")     # krawędź tnąca
    g.rect(ox + 15, oy + 5, 1, 7, "panel")           # cień prawy
    g.px(ox + 6, oy + 6, "void-2")                   # otwór
    g.rect(ox + 16, oy + 6, 6, 3, "flesh-dark")      # rękojeść
    g.rect(ox + 16, oy + 6, 6, 1, "flesh")
    g.rect(ox + 16, oy + 8, 6, 1, "scab")


def icon_boon_butcher() -> Grid:
    g = Grid(24, 24)
    cleaver(g, 0, 3)
    g.outline()
    return g


def icon_bane_butcher() -> Grid:  # waga z Duszą – Pokuta przeważa (drożej)
    g = Grid(24, 24)
    g.rect(11, 3, 2, 16, "ash-light")
    g.rect(11, 3, 1, 16, "bone-shade")
    g.line(3, 7, 20, 11, "ash-light")
    g.line(3, 6, 20, 10, "bone-shade")
    g.line(4, 8, 2, 13, "flesh-dark")
    g.line(4, 8, 7, 13, "flesh-dark")
    g.rect(1, 13, 8, 2, "flesh-dark")
    g.line(19, 12, 17, 17, "flesh-dark")
    g.line(19, 12, 22, 17, "flesh-dark")
    g.rect(15, 17, 9, 2, "flesh-dark")
    g.disc(19.5, 14.5, 2.5, "bone-shade")             # Dusza na cięższej szali
    g.px(18, 13, "bone")
    g.rect(8, 19, 8, 2, "panel")
    g.rect(8, 19, 8, 1, "ash-light")
    g.outline()
    return g


def icon_boon_penitent() -> Grid:  # bicz pokutny z różańcem
    g = Grid(24, 24)
    g.rect(3, 3, 3, 8, "flesh-dark")
    g.rect(3, 3, 1, 8, "flesh")
    g.rect(3, 11, 3, 1, "scab")
    for i, (x1, y1) in enumerate(((8, 21), (12, 20), (15, 17))):
        g.line(5, 12, x1, y1, "flesh" if i != 1 else "bone-shade")
    for (x, y) in ((9, 4), (12, 5), (15, 7), (17, 10), (18, 13), (17, 16)):
        g.rect(x, y, 2, 2, "bone-shade")
        g.px(x, y, "bone")
    g.rect(16, 18, 1, 4, "bone-shade")
    g.rect(15, 19, 3, 1, "bone-shade")
    g.outline()
    return g


def icon_bane_penitent() -> Grid:  # tasak przekreślony – Wyroki drożej
    g = Grid(24, 24)
    cleaver(g, 0, 4)
    for d in range(2):
        g.line(2 + d, 3, 20 + d, 21, "scab")
        g.line(20 + d, 3, 2 + d, 21, "scab")
    g.outline()
    return g


def icon_boon_gambler() -> Grid:  # kość, pip łaski = szansa na Ocalonego
    g = Grid(24, 24)
    g.rect(4, 4, 16, 16, "bone-shade")
    g.rect(4, 4, 15, 1, "bone")
    g.rect(4, 4, 1, 15, "bone")
    g.rect(19, 5, 1, 15, "flesh")
    g.rect(5, 19, 15, 1, "flesh")
    for (x, y) in ((7, 7), (15, 15)):
        g.rect(x, y, 2, 2, "void")
    g.rect(11, 11, 2, 2, "grace")
    g.px(11, 11, "grace-dark")
    g.outline()
    return g


def icon_bane_gambler() -> Grid:  # klepsydra z szybkim strumieniem
    g = Grid(24, 24)
    g.rect(5, 2, 14, 2, "flesh-dark")
    g.rect(5, 20, 14, 2, "flesh-dark")
    g.rect(5, 2, 14, 1, "flesh")
    for y in range(4, 20):
        t = abs(y - 11.5) / 8.0
        half = max(1, round(6 * t))
        g.rect(12 - half, y, 2 * half, 1, "panel")
        g.px(12 - half, y, "ash-light")
    for y in range(4, 8):
        t = abs(y - 11.5) / 8.0
        half = max(1, round(6 * t)) - 1
        g.rect(12 - half, y, 2 * half, 1, "flesh")
    for y in range(15, 20):
        t = abs(y - 11.5) / 8.0
        half = max(1, round(6 * t)) - 1
        g.rect(12 - half, y, 2 * half, 1, "flesh")
    g.rect(11, 8, 2, 8, "bone-shade")                 # strumień
    for (x, y) in ((20, 7), (21, 11), (20, 15)):      # kreski pędu
        g.rect(x, y, 3, 1, "bone-shade")
    g.outline()
    return g


def icon_boon_clockmaker() -> Grid:  # kaptur Kata nad Skrzynią Kluczy
    g = Grid(24, 24)
    g.poly([(6, 12), (12, 2), (18, 12)], "panel")
    g.poly([(6, 12), (12, 2), (12, 12)], "ash-light")
    g.rect(9, 7, 6, 3, "void")
    g.px(10, 8, "alarm")
    g.px(13, 8, "alarm")
    g.rect(3, 13, 18, 8, "flesh-dark")
    g.rect(3, 13, 18, 1, "flesh")
    g.rect(3, 16, 18, 1, "scab")
    g.rect(11, 16, 2, 3, "bone-shade")
    g.px(11, 18, "void")
    g.outline()
    return g


def _hood(g: Grid) -> None:
    """Kaptur Kata (motyw icon_boon_clockmaker): panel, lewa połowa ash-light (światło z lewej-góry), oczy alarm."""
    g.poly([(5, 12), (12, 1), (19, 12)], "panel")
    g.poly([(5, 12), (12, 1), (12, 12)], "ash-light")
    g.rect(10, 7, 4, 2, "void")
    g.px(10, 7, "alarm")
    g.px(13, 7, "alarm")


def _drop(g: Grid, x: int, top: int) -> None:
    """Kropla krwi 5×8 (x = lewa kolumna): grot u góry, brzuch; cień scab z prawej-dołu, blik bone-shade z lewej."""
    g.rect(x + 2, top, 1, 2, "blood")
    g.rect(x + 1, top + 2, 3, 1, "blood")
    g.rect(x, top + 3, 5, 4, "blood")
    g.rect(x + 1, top + 7, 3, 1, "scab")
    g.rect(x + 4, top + 4, 1, 3, "scab")
    g.px(x + 1, top + 4, "bone-shade")


def _token(g: Grid, x: int, top: int) -> None:
    """Żeton 5×5 (krew ograniczona, ta sama pozycja co brzuch kropli): flesh-dark, blik flesh, wcięcie void-2 –
    bez czerwieni krwi."""
    g.rect(x + 1, top + 2, 3, 1, "flesh")
    g.rect(x, top + 3, 5, 3, "flesh-dark")
    g.rect(x + 1, top + 6, 3, 1, "scab")
    g.px(x, top + 3, "flesh")
    g.px(x + 1, top + 3, "flesh")
    g.px(x + 2, top + 4, "void-2")


def icon_bane_clockmaker(reduced: bool = False) -> Grid:  # kaptur Kata nad 3 kroplami – utrzymanie Kata ×3
    g = Grid(24, 24)
    _hood(g)
    for x in (2, 9, 16):
        (_token if reduced else _drop)(g, x, 14)
    g.outline()
    return g


ICONS = {
    "icon_boon_butcher": (icon_boon_butcher, "tasak – Wyroki tańsze"),
    "icon_bane_butcher": (icon_bane_butcher, "waga z Duszą – Pokuta droższa"),
    "icon_boon_penitent": (icon_boon_penitent, "bicz pokutny z różańcem – Pokuta tańsza"),
    "icon_bane_penitent": (icon_bane_penitent, "tasak przekreślony scab – Wyroki droższe"),
    "icon_boon_gambler": (icon_boon_gambler, "kość z pipem grace – +pkt szansy na Ocalonego"),
    "icon_bane_gambler": (icon_bane_gambler, "klepsydra z szybkim strumieniem – piasek szybciej"),
    "icon_boon_clockmaker": (icon_boon_clockmaker, "kaptur Kata nad Skrzynią Kluczy – Kat na start"),
    "icon_bane_clockmaker": (icon_bane_clockmaker, "kaptur Kata nad trzema kroplami krwi – utrzymanie Kata ×3"),
}

# ---- pieczęcie Paktu 24×24 (SVG makiety ScreenPactChoice: ośmiokąt z kolcami scab, sześciokąt blood, znak)
SPIKES = [(12, 1), (15, 4), (19, 3), (20, 7), (23, 9), (21, 13), (23, 17), (19, 18), (17, 22), (13, 20), (9, 23),
          (7, 19), (3, 18), (4, 14), (1, 11), (4, 8), (3, 4), (7, 4)]
HEX = [(12, 4), (18, 7), (18, 17), (12, 20), (6, 17), (6, 7)]


HEX_IN = [(12, 5), (17, 7.6), (17, 16.4), (12, 19), (7, 16.4), (7, 7.6)]


def seal(sign, reduced: bool = False) -> Grid:
    """reduced (krew ograniczona, system: „pieczęć w scab bez blood”): sześciokąt scab z obrysem void."""
    g = Grid(24, 24)
    g.poly(SPIKES, "scab")
    if reduced:
        g.poly(HEX, "void")
        g.poly(HEX_IN, "scab")
    else:
        g.poly(HEX, "blood")
    sign(g)
    g.outline("ink")
    return g


def sign_hours(g: Grid) -> None:
    g.rect(9, 7, 6, 1, "bone")
    g.rect(10, 8, 4, 2, "flesh")
    g.rect(11, 10, 2, 2, "flesh-dark")
    g.rect(10, 12, 4, 2, "flesh")
    g.rect(9, 14, 6, 1, "bone")


def sign_flesh(g: Grid) -> None:
    g.rect(8, 8, 8, 7, "bone")
    g.rect(9, 7, 6, 1, "bone")
    g.rect(9, 15, 6, 1, "bone-shade")
    g.rect(10, 10, 1, 2, "void")
    g.rect(13, 10, 1, 2, "void")
    g.rect(11, 13, 2, 1, "void")


def sign_flock(g: Grid) -> None:
    g.rect(9, 7, 6, 1, "grace")
    g.px(8, 8, "grace")
    g.px(15, 8, "grace")
    g.rect(10, 9, 4, 3, "bone")
    g.rect(9, 12, 6, 4, "ash-light")
    g.rect(11, 10, 2, 1, "void")


SEALS = {
    "pact_seal_pact_of_hours": (sign_hours, "pieczęć Paktu Godzin – klepsydra"),
    "pact_seal_pact_of_flesh": (sign_flesh, "pieczęć Paktu Ciała – maska"),
    "pact_seal_pact_of_the_flock": (sign_flock, "pieczęć Paktu Trzody – kaptur z aureolą grace (łaska: pomocnicy)"),
}


def arrow(left: bool) -> Grid:
    """SelectArrow: grot `bone` 9×12 (×4 = 36×48, path makiety), schodki co 2 px."""
    g = Grid(9, 12)
    for x in range(8):
        k = x // 2
        for y in range(2 * k, 12 - 2 * k):
            g.px((7 - x) if left else x, y, "bone")
    return g


def seal_mark() -> Grid:
    """Znak na przycisku SEAL THE PACT (8×8 ×3, SVG makiety): scab, alarm, bone."""
    g = Grid(8, 8)
    g.rect(1, 1, 6, 6, "scab")
    g.rect(2, 2, 4, 4, "alarm")
    g.rect(3, 3, 2, 2, "bone")
    return g


def light_cone() -> Grid:
    """Snop światła planszy odblokowania 200×360 (×3 = 600×1080) – algorytm Rays makiety, tylko `bone-shade`."""
    g = Grid(200, 360)
    for y in range(360):
        half = 12 + y * 0.26
        for x in range(200):
            d = abs(x - 100)
            if d < half and x % 2 == 0 and y % 2 == 0 and (d < half * 0.6 or (x + y) % 4 == 0):
                g.px(x, y, "bone-shade")
    return g


def write_grids() -> list[Path]:
    out = []
    for gid, (fn, note) in ICONS.items():
        out.append(write_grid(gid, f"assets/sprites/characters/{gid}.png", [fn()],
                              f"M11 · ikona karty plusa/minusa 24×24 ×2 (Q-205): {note} · ROBOCZE"))
    out.append(write_grid("icon_bane_clockmaker_reduced", "assets/sprites/characters/icon_bane_clockmaker_reduced.png",
                          [icon_bane_clockmaker(True)],
                          "M11 · ikona minusa 24×24 ×2 – krew ograniczona: kaptur Kata nad trzema żetonami flesh-dark"
                          " (bez krwi) · ROBOCZE"))
    for gid, (fn, note) in SEALS.items():
        out.append(write_grid(gid, f"assets/sprites/ui/{gid}.png", [seal(fn)],
                              f"M11 · {note}, 24×24 ×3 (PactCard 72×72) · ROBOCZE"))
        out.append(write_grid(gid + "_reduced", f"assets/sprites/ui/{gid}_reduced.png", [seal(fn, True)],
                              f"M11 · {note} – krew ograniczona (scab bez blood), 24×24 ×3 · ROBOCZE"))
    out.append(write_grid("icon_select_arrow_left", "assets/sprites/ui/icon_select_arrow_left.png", [arrow(True)],
                          "M11 · SelectArrow – grot w lewo 9×12 ×4"))
    out.append(write_grid("icon_select_arrow_right", "assets/sprites/ui/icon_select_arrow_right.png", [arrow(False)],
                          "M11 · SelectArrow – grot w prawo 9×12 ×4"))
    out.append(write_grid("icon_pact_seal_mark", "assets/sprites/ui/icon_pact_seal_mark.png", [seal_mark()],
                          "M11 · znak przycisku SEAL THE PACT 8×8 ×3"))
    out.append(write_grid("unlock_light_cone", "assets/sprites/characters/unlock_light_cone.png", [light_cone()],
                          "M11 · snop światła planszy odblokowania 200×360 ×3 (dither bone-shade, bez alfy)"))
    return out


def main() -> int:
    import_art()
    for p in write_grids():
        r = subprocess.run([sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(p), "--preview", "8"],
                           capture_output=True, text=True)
        if r.returncode:
            print(r.stderr, file=sys.stderr)
            return 1
    print("M11: postacie, tła, _reduced, miniatury, 8 ikon plusa/minusa (+ _reduced minusa Zegarmistrza), 3 pieczęcie, strzałki, snop")
    return 0


if __name__ == "__main__":
    sys.exit(main())
