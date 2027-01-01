#!/usr/bin/env python3
"""Wykaz wyposażenia (24.12.2026, wybór autora: teczka obok paska perków + druk) – ARCHIWUM: teczka usunięta z gry 01.01.2027.

  form    art/v3/archiwum_teczka/form_gear.png       880×720   druk: pasek i kreska pod tytułem (do 6 pozycji)
          art/v3/archiwum_teczka/form_gear_tall.png  880×1000  ten sam druk, wyższy (więcej pozycji)
          Teksty, ikony i linijki pozycji rysuje gra (GearSheet).
  folder  art/v3/archiwum_teczka/gear_folder.png      3 klatki 56×58 (na ekranie ×2, Nearest): spoczynek, najechana
          (kartki wyżej), pusta. Skórzana aktówka z klamrami i pieczęcią firmy. Pixel art, tylko tokeny palety; liczbę na tabliczce pisze gra (GearFolder).

Użycie: python3 art/v3/gen_gear_list.py [form folder]   |   … board <plik.png>  (plansza 3 propozycji ×4)
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
FORMS = {"form_gear": (880, 720, 167), "form_gear_tall": (880, 1000, 173)}  # w, h, ziarno papieru
BAND = (30, 56)  # jak form_abandon = GearSheet.HEAD
TITLE_Y = 132
FW, FH = 56, 58  # klatka teczki (GearFolder.CELL)
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}


def build_form() -> None:
    import gen_char_forms as cf
    for name, (w, h, seed) in FORMS.items():
        img = cf.sheet(w, h, seed, lambda d, x1=w - 22: cf.rule(d, TITLE_Y, cf.X0, x1), band=BAND, wear=0.26)
        img.save(ROOT / f"art/v3/archiwum_teczka/{name}.png", optimize=True)


def c(name: str) -> tuple:
    return tuple(int(TOK[name][i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def _shape(d: ImageDraw.ImageDraw, r: tuple, fill: str, cut: int = 1) -> None:
    """Prostokąt z obrysem i rogami ściętymi o `cut` px."""
    x0, y0, x1, y1 = r
    pts = [(x0 + cut, y0), (x1 - cut, y0), (x1, y0 + cut), (x1, y1 - cut), (x1 - cut, y1), (x0 + cut, y1),
           (x0, y1 - cut), (x0, y0 + cut)]
    d.polygon(pts, fill=c(fill), outline=c("void"))


def _page(d: ImageDraw.ImageDraw, r: tuple, tone: str) -> None:
    """Wystająca kartka: obrys, papier, wiersze pisma."""
    x0, y0, x1, y1 = r
    d.rectangle(r, fill=c(tone), outline=c("void"))
    for i, y in enumerate(range(y0 + 3, y1 - 1, 2)):
        d.line([(x0 + 3, y), (x1 - 3 - 3 * (i % 2), y)], fill=c("scab" if i == 0 else "flesh"))


def _seal(d: ImageDraw.ImageDraw, x: int, y: int, off: bool = False) -> None:
    """Pieczęć firmy 11×11: lak z wyciśniętym krzyżem jak na automacie (środek x, y); ciemny, żeby nie wyglądał jak apteczka."""
    lo, mid, hi = ("scab-dark", "scab", "scab") if off else ("scab", "blood", "alarm")
    d.polygon([(x - 3, y - 5), (x + 3, y - 5), (x + 5, y - 3), (x + 5, y + 3), (x + 3, y + 5), (x - 3, y + 5),
               (x - 5, y + 3), (x - 5, y - 3)], fill=c(mid), outline=c("void"))
    d.line([(x - 3, y + 4), (x + 3, y + 4)], fill=c(lo))
    d.line([(x + 4, y - 2), (x + 4, y + 3)], fill=c(lo))
    d.line([(x - 3, y - 4), (x + 1, y - 4)], fill=c(hi))
    d.line([(x - 4, y - 3), (x - 4, y)], fill=c(hi))
    d.line([(x, y - 3), (x, y + 3)], fill=c("void" if off else "scab-deep"))
    d.line([(x - 2, y - 1), (x + 2, y - 1)], fill=c("void" if off else "scab-deep"))


def _plate(d: ImageDraw.ImageDraw, r: tuple, state: str) -> None:
    """Tabliczka na liczbę (GearFolder.PLATE = pole wewnątrz obrysu, ×2)."""
    x0, y0, x1, y1 = r
    d.rectangle(r, fill=c("bone" if state == "hover" else "bone-shade"), outline=c("void"))
    d.line([(x0 + 1, y1 - 1), (x1 - 1, y1 - 1)], fill=c("flesh"))


def briefcase(state: str) -> Image.Image:
    """Aktówka: rączka, klapa z pieczęcią, dwa paski z klamrami, wystające papiery."""
    im = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    up = 4 if state == "hover" else 0
    if state != "empty":
        _page(d, (7, 11 - up, 27, 24), "bone-shade")
        _page(d, (26, 9 - up, 48, 24), "bone")
    # rączka: gruby łuk na dwóch metalowych uchwytach
    d.polygon([(17, 17), (17, 7), (20, 4), (35, 4), (38, 7), (38, 17), (33, 17), (33, 9), (22, 9), (22, 17)],
              fill=c("scab"), outline=c("void"))
    d.line([(20, 5), (35, 5)], fill=c("flesh-dark"))
    d.line([(18, 7), (18, 13)], fill=c("flesh-dark"))
    for x in (16, 32):
        d.rectangle([x, 14, x + 7, 18], fill=c("flesh"), outline=c("void"))
        d.line([(x + 1, 15), (x + 6, 15)], fill=c("bone-shade"))
    # korpus
    _shape(d, (1, 17, 54, 57), "scab-dark", 3)
    d.line([(3, 55), (52, 55)], fill=c("scab-deep"))
    d.line([(4, 56), (51, 56)], fill=c("scab-deep"))
    for y in range(40, 53, 2):  # szew boczny
        for x in (4, 51):
            im.putpixel((x, y), c("flesh-dark"))
    # klapa: jaśniejsza skóra, blik u góry, szew przy dolnej krawędzi
    d.polygon([(4, 17), (51, 17), (54, 20), (54, 34), (49, 39), (6, 39), (1, 34), (1, 20)], fill=c("scab"),
              outline=c("void"))
    d.line([(4, 18), (51, 18)], fill=c("flesh-dark"))
    d.line([(2, 20), (2, 32)], fill=c("flesh-dark"))
    d.line([(7, 38), (48, 38)], fill=c("scab-dark"))
    for x in range(8, 48, 2):
        im.putpixel((x, 36), c("flesh-dark"))
    for x, y in [(6, 24), (7, 24), (20, 32), (21, 33), (37, 23), (38, 23), (50, 28), (49, 29)]:  # przetarcia
        im.putpixel((x, y), c("flesh-dark"))
    # paski z klamrami
    for x in (8, 41):
        d.rectangle([x, 18, x + 6, 48], fill=c("scab-dark"), outline=c("void"))
        d.line([(x + 1, 19), (x + 1, 47)], fill=c("flesh-dark"))
        d.rectangle([x - 1, 35, x + 7, 43], fill=c("bone-shade"), outline=c("void"))
        d.line([(x, 36), (x + 6, 36)], fill=c("bone"))
        d.rectangle([x + 2, 38, x + 4, 40], fill=c("scab-dark"), outline=c("void"))
    _seal(d, 27, 27, state == "empty")
    _plate(d, (17, 41, 38, 54), state)
    return im


def binder(state: str) -> Image.Image:
    """Segregator: gruby grzbiet z otworem na palec, okładka, kolorowe przekładki."""
    im = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    up = 3 if state == "hover" else 0
    if state != "empty":
        _page(d, (20, 7 - up, 47, 40), "bone-shade")
        _page(d, (17, 10 - up, 44, 40), "bone")
        for i, tone in enumerate(["blood", "flesh", "bone-shade"]):  # przekładki z boku
            d.rectangle([44, 19 + i * 10, 53 + up // 2, 27 + i * 10], fill=c(tone), outline=c("void"))
    _shape(d, (4, 13, 48, 57), "scab", 2)
    d.line([(17, 14), (46, 14)], fill=c("flesh-dark"))
    d.line([(17, 56), (46, 56)], fill=c("scab-dark"))
    d.rectangle([4, 13, 16, 57], fill=c("scab-dark"), outline=c("void"))
    d.line([(5, 14), (5, 56)], fill=c("flesh-dark"))
    d.ellipse([6, 41, 14, 49], fill=c("bone-shade"), outline=c("void"))
    d.ellipse([8, 43, 12, 47], fill=c("void"))
    d.rectangle([7, 18, 13, 34], fill=c("bone-shade"), outline=c("void"))
    for y in (21, 24, 27, 30):
        d.line([(9, y), (11, y)], fill=c("scab"))
    _seal(d, 32, 26, state == "empty")
    _plate(d, (21, 39, 42, 52), state)
    return im


def clipboard(state: str) -> Image.Image:
    """Podkładka z klipsem: spis z odhaczonymi pozycjami i pieczęć."""
    im = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _shape(d, (6, 6, 49, 57), "scab", 3)
    d.line([(9, 7), (46, 7)], fill=c("flesh-dark"))
    d.line([(7, 9), (7, 54)], fill=c("flesh-dark"))
    if state != "empty":
        d.rectangle([12, 13, 46, 53], fill=c("bone-shade"), outline=c("void"))
        d.polygon([(10, 11), (44, 11), (44, 45), (38, 51), (10, 51)], fill=c("bone"), outline=c("void"))
        d.polygon([(38, 51), (38, 45), (44, 45)], fill=c("flesh"), outline=c("void"))
        for i in range(3):
            y = 18 + i * 6
            d.rectangle([13, y, 16, y + 3], fill=c("blood"))
            d.line([(19, y + 1), (40 - 4 * (i % 2), y + 1)], fill=c("scab"))
        if state == "hover":
            d.line([(11, 12), (43, 12)], fill=c("alarm"))
    d.polygon([(18, 13), (18, 7), (22, 5), (22, 1), (33, 1), (33, 5), (37, 7), (37, 13)], fill=c("flesh"),
              outline=c("void"))
    d.line([(19, 8), (36, 8)], fill=c("bone-shade"))
    d.rectangle([26, 3, 29, 5], fill=c("void"))
    _plate(d, (12, 38, 33, 51), state)
    _seal(d, 43, 50, state == "empty")
    return im


PROPOSALS = [briefcase, binder, clipboard]  # w grze: pierwsza


def tape(draw) -> Image.Image:
    im = Image.new("RGBA", (FW * 3, FH), (0, 0, 0, 0))
    for i, st in enumerate(["idle", "hover", "empty"]):
        im.paste(draw(st), (i * FW, 0))
    return im


def build_folder() -> None:
    out = ROOT / "art/v3/archiwum_teczka/gear_folder.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    tape(PROPOSALS[0]).save(out, optimize=True)


def build_board(out: Path) -> None:
    """Plansza propozycji ×4: wiersz = propozycja, kolumny = spoczynek, najechana, pusta."""
    pad = 12
    im = Image.new("RGBA", (FW * 3 + pad * 4, (FH + pad) * 3 + pad), c("panel"))
    for i, fn in enumerate(PROPOSALS):
        for k, st in enumerate(["idle", "hover", "empty"]):
            cell = fn(st)
            im.paste(cell, (pad + k * (FW + pad), pad + i * (FH + pad)), cell)
    im.resize((im.width * 4, im.height * 4), Image.NEAREST).save(out)


if __name__ == "__main__":
    if sys.argv[1:2] == ["board"]:
        build_board(Path(sys.argv[2]))
        sys.exit()
    todo = sys.argv[1:] or ["form", "folder"]
    if "form" in todo:
        build_form()
    if "folder" in todo:
        build_folder()
