"""Generator grafik menu M12 (ROBOCZE placeholdery, Q-005, Q-217): znak logo `logo_mark` i 5 ilustracji intro
560×200 (×3 = 1680×600) złożonych z istniejących sprite'ów gry w całkowitych skalach + tło z cegieł rysowane
tokenami. Kolory WYŁĄCZNIE z art/palette.json; alfa 0/255; bez tekstu w grafice (napisy robi UI).

Plansza 3 (piwnica) ma wariant `_reduced`: Zsyp i Maszyna w wersji `_reduced`, bez plam.

Użycie: PYTHONUSERBASE=~/Library/Python/3.9 python3 art/menu/gen_menu.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PAL = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))["colors"]
OUT = ROOT / "assets/sprites/menu"
PREV = ROOT / "art/previews"
W, H = 560, 200


def c(tok: str) -> tuple[int, int, int, int]:
    h = PAL[tok].lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255


def sprite(rel: str, scale: int) -> Image.Image:
    im = Image.open(ROOT / rel).convert("RGBA")
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)


def paste(dst: Image.Image, im: Image.Image, x: int, y: int) -> None:
    dst.alpha_composite(im, (x, y))


def rect(im: Image.Image, x: int, y: int, w: int, h: int, tok: str) -> None:
    col = c(tok)
    for yy in range(max(0, y), min(im.height, y + h)):
        for xx in range(max(0, x), min(im.width, x + w)):
            im.putpixel((xx, yy), col)


def dither(im: Image.Image, x: int, y: int, w: int, h: int, tok: str, phase: int = 0) -> None:
    col = c(tok)
    for yy in range(max(0, y), min(im.height, y + h)):
        for xx in range(max(0, x), min(im.width, x + w)):
            if (xx + yy + phase) % 2 == 0:
                im.putpixel((xx, yy), col)


def bricks(im: Image.Image, y0: int, y1: int) -> None:
    """Ściana: cegły `panel` 16×7 ze spoinami `wall-seam`, zacieki `scab` nie (to krew) – tylko cień u góry."""
    rect(im, 0, y0, im.width, y1 - y0, "panel")
    for y in range(y0, y1):
        row = (y - y0) // 8
        if (y - y0) % 8 == 7:
            for x in range(im.width):
                im.putpixel((x, y), c("wall-seam"))
            continue
        off = 8 if row % 2 else 0
        for x in range(im.width):
            if (x + off) % 16 == 15:
                im.putpixel((x, y), c("wall-seam"))
    dither(im, 0, y0, im.width, 16, "void-2")
    dither(im, 0, y0, im.width, 6, "void", 1)


def floor(im: Image.Image, y0: int) -> None:
    rect(im, 0, y0, im.width, im.height - y0, "void-2")
    rect(im, 0, y0, im.width, 2, "void")
    for x in range(0, im.width, 40):
        rect(im, x, y0 + 2, 1, im.height - y0 - 2, "void")
    dither(im, 0, im.height - 10, im.width, 10, "void")


def frame(im: Image.Image) -> None:
    """Winieta ditherem `void` przy krawędziach (zamiast przezroczystości)."""
    dither(im, 0, 0, 10, im.height, "void")
    dither(im, im.width - 10, 0, 10, im.height, "void")
    rect(im, 0, 0, im.width, 1, "void")
    rect(im, 0, im.height - 1, im.width, 1, "void")
    rect(im, 0, 0, 1, im.height, "void")
    rect(im, im.width - 1, 0, 1, im.height, "void")


def chain(im: Image.Image, x: int, y0: int, y1: int) -> None:
    """Łańcuch pionowy: ogniwa 4×6 `ash-light`/`panel` z obrysem `void`, co drugie bokiem."""
    y = y0
    i = 0
    while y < y1:
        if i % 2 == 0:
            rect(im, x - 2, y, 5, 7, "void")
            rect(im, x - 1, y + 1, 3, 5, "ash-light")
            rect(im, x, y + 2, 1, 3, "void")
        else:
            rect(im, x - 1, y, 3, 7, "void")
            rect(im, x, y + 1, 1, 5, "panel")
        y += 6
        i += 1


def contract(im: Image.Image, x: int, y: int) -> None:
    """Cyrograf: pergamin `bone-shade` z cieniem `flesh`, wiersze `flesh-dark`, podpis `scab` (tusz, nie krew)."""
    w, h = 120, 92
    rect(im, x + 3, y + 3, w, h, "void")
    rect(im, x, y, w, h, "void")
    rect(im, x + 1, y + 1, w - 2, h - 2, "bone-shade")
    rect(im, x + 1, y + 1, w - 2, 2, "bone")
    rect(im, x + 1, y + h - 4, w - 2, 3, "flesh")
    for i, ln in enumerate([96, 88, 100, 72, 94, 60]):
        rect(im, x + 10, y + 12 + i * 9, ln, 2, "flesh-dark")
    sig = [(0, 4), (1, 3), (2, 2), (3, 3), (4, 4), (5, 3), (6, 2), (7, 1), (8, 2), (9, 3), (10, 4), (11, 4),
           (12, 3), (13, 2), (14, 2), (15, 3), (16, 4), (17, 5), (18, 4), (19, 3), (20, 2), (21, 3), (22, 4)]
    for sx, sy in sig:
        rect(im, x + 14 + sx * 2, y + 68 + sy, 2, 2, "scab")


def quill(im: Image.Image, x: int, y: int) -> None:
    for i in range(26):
        rect(im, x + i, y - i, 2, 2, "void")
    for i in range(4, 22):
        rect(im, x + i + 1, y - i - 3, 2, 3, "bone-shade")
        rect(im, x + i - 1, y - i + 1, 2, 2, "bone")


def save(im: Image.Image, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    im.save(OUT / f"{name}.png")
    PREV.mkdir(parents=True, exist_ok=True)
    im.resize((im.width * 2, im.height * 2), Image.NEAREST).save(PREV / f"{name}_x2.png")


def base() -> Image.Image:
    im = Image.new("RGBA", (W, H), c("void"))
    bricks(im, 0, 160)
    floor(im, 160)
    return im


def slide_pact() -> Image.Image:
    im = base()
    paste(im, sprite("assets/sprites/characters/demon_counter_centre.png", 2), 70, 200 - 160)
    contract(im, 300, 52)
    paste(im, sprite("assets/sprites/counter/counter_item_seal.png", 3), 386, 116)
    quill(im, 432, 70)
    chain(im, 24, 0, 150)
    chain(im, 536, 0, 150)
    frame(im)
    return im


def slide_hourglass() -> Image.Image:
    im = base()
    hg = sprite("assets/sprites/ui/ui_hourglass.png", 8)
    paste(im, hg, (W - hg.width) // 2, 200 - 12 - hg.height)
    for x in (200, 360):
        chain(im, x, 0, 40)
    for x in (120, 440):
        chain(im, x, 0, 150)
    dm = sprite("assets/sprites/characters/demon_portrait.png", 3)
    paste(im, dm, 30, 20)
    frame(im)
    return im


def slide_cellar(reduced: bool) -> Image.Image:
    im = Image.new("RGBA", (W, H), c("void"))
    bricks(im, 0, 120)
    floor(im, 120)
    suf = "_reduced" if reduced else ""
    paste(im, sprite(f"assets/sprites/cellar/cellar_chute{suf}.png", 2), 16, 4)
    for i, v in enumerate(("victim_light", "victim_medium", "victim_heavy")):
        paste(im, sprite(f"assets/sprites/victims/{v}.png", 2), 150 + i * 64, 116 - 72 + 40)
    if not reduced:
        for i, (st, x) in enumerate((("stain_1", 392), ("stain_3", 470), ("stain_2", 430))):
            paste(im, sprite(f"assets/sprites/gore/{st}.png", 3), x, 172 + (i % 2) * 6)
    paste(im, sprite(f"assets/sprites/machines/machine_rack{suf}.png", 2), 400, 70)
    frame(im)
    return im


def slide_years() -> Image.Image:
    im = base()
    yr = sprite("assets/sprites/ui/icon_years.png", 4)
    for i in range(6):
        paste(im, yr, 40 + i * 44, 150 - yr.height - (i % 2) * 18)
    paste(im, sprite("assets/sprites/characters/demon_counter_centre.png", 2), 390, 200 - 160)
    chain(im, 330, 0, 150)
    frame(im)
    return im


def slide_scars() -> Image.Image:
    im = base()
    dither(im, 0, 0, W, 160, "void", 0)
    sil = sprite("assets/sprites/victims/victim_heavy.png", 3)
    px = sil.load()
    for yy in range(sil.height):
        for xx in range(sil.width):
            if px[xx, yy][3]:
                px[xx, yy] = c("void") if px[xx, yy][:3] == c("void")[:3] else c("panel")
    paste(im, sil, 120, 196 - sil.height)
    hg = sprite("assets/sprites/ui/ui_hourglass_alarm.png", 4)
    paste(im, hg, 300, 186 - hg.height)
    sc = sprite("assets/sprites/ui/icon_scar.png", 5)
    paste(im, sc, 420, 70)
    paste(im, sc, 456, 118)
    frame(im)
    return im


def menu_cellar() -> Image.Image:
    """Tło prawej części menu głównego 384×360 (×3 = 1152×1080): ściana z cegieł do y 264 (×3 = 792), posadzka
    z kaflami, dwa łańcuchy, rura z mocowaniami żarówek u góry; lewa krawędź – dither `void` (przejście do kolumny
    menu). Bez krwi (plamy to osobne węzły BloodStain-podobne w scenie – tylko przy krwi pełnej)."""
    im = Image.new("RGBA", (384, 360), c("void"))
    bricks(im, 0, 264)
    floor(im, 264)
    rect(im, 0, 8, 384, 4, "void")
    rect(im, 0, 9, 384, 1, "flesh")
    rect(im, 0, 10, 384, 1, "flesh-dark")
    for x in range(28, 384, 60):
        rect(im, x - 2, 12, 5, 3, "void")
        rect(im, x - 1, 12, 3, 2, "ash-light")
    chain(im, 132, 12, 200)
    chain(im, 300, 12, 150)
    dither(im, 0, 0, 12, 360, "void")
    dither(im, 0, 0, 6, 360, "void", 1)
    return im


def logo_mark() -> Image.Image:
    """Znak logo 48×48: klepsydra gry ×2 na skrzyżowanych łańcuchach, płyta `void-2` z ramką `scab`."""
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    rect(im, 2, 2, 44, 44, "void")
    rect(im, 4, 4, 40, 40, "scab")
    rect(im, 6, 6, 36, 36, "void-2")
    for i in range(36):
        for (x, y) in ((6 + i, 6 + i), (41 - i, 6 + i)):
            if i % 6 < 4:
                im.putpixel((x, y), c("ash-light"))
            else:
                im.putpixel((x, y), c("panel"))
    hg = sprite("assets/sprites/ui/ui_hourglass.png", 2)
    paste(im, hg, (48 - hg.width) // 2, (48 - hg.height) // 2)
    return im


def main() -> int:
    save(slide_pact(), "intro_pact")
    save(slide_hourglass(), "intro_hourglass")
    save(slide_cellar(False), "intro_cellar")
    save(slide_cellar(True), "intro_cellar_reduced")
    save(slide_years(), "intro_years")
    save(slide_scars(), "intro_scars")
    save(logo_mark(), "logo_mark")
    save(menu_cellar(), "menu_cellar")
    print("menu: 6 plansz intro + logo_mark → assets/sprites/menu/")
    return 0


if __name__ == "__main__":
    sys.exit(main())
