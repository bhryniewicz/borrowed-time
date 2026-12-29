#!/usr/bin/env python3
"""Grafiki DZIENNIKA (zakładka prawego panelu, 28.12.2026; scripts/ui/journal/) – ROBOCZE (`placeholder`).

  assets/sprites/v3/journal/journal-bg.png  1401×1080 tło: kancelaria autora z menu (src/menu_biuro_autor.webp, ta sama
                                            malowana seria co Maszyny i Alembik) w kadrze na pisarzy; zieleń okien
                                            przechodzi w stare złoto – barwę Dziennika
  assets/ui/journal/sheet_{1,2}.png         600×716 arkusz statystyk (papier i pasek firmy, blade linijki)
  assets/ui/journal/card_{1,2,3}.png        140×232 kartoteka stwora (na zdjęcie, nazwę i liczbę zabitych)
  assets/sprites/v3/journal/glyph_{stats,creatures}.png  84×84 ikony kategorii w stylu glifów Maszyn
                                            (stats – „glify”, creatures – „stwor”: miniatura bossa)
Uruchom: python3 art/v3/gen_journal.py [tlo druki glify stwor]
"""
import colorsys
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import firm_sheet as fs
import gen_icons_painted as ip
import gen_machine_permits as mp
import gen_share_track as st

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
UI, ART = ROOT / "assets/ui/journal", ROOT / "assets/sprites/v3/journal"
FIELD = (1401, 1080)
CROP_X = 84  # lewa krawędź kadru w skali 1080 px: pisarz z kartą na osi pola
GOLD_HUE = 0.105  # barwa `gold`
BOSS_GAIN = 1.2  # jaśniej niż w sali: ikona stoi na ciemnym kamieniu
SHEET, CARD = (600, 716), (140, 232)  # = StatsSheet.SIZE, CreatureCard.SIZE


def save(img, path):
    img.save(path, optimize=True)
    print(path.relative_to(ROOT), img.size)


def tlo():
    src = np.asarray(Image.open(HERE / "src/menu_biuro_autor.webp").convert("RGB")).astype(np.float32)
    k = FIELD[1] / src.shape[0]
    big = cv2.resize(src, (round(src.shape[1] * k), FIELD[1]), interpolation=cv2.INTER_CUBIC)
    a = np.clip(big[:, CROP_X:CROP_X + FIELD[0]] / 255, 0, 1)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    green = np.clip((g - np.maximum(r, b)) / np.maximum(g, 1e-3) * 8, 0, 1)[..., None]
    v = a.max(-1)
    sat = np.clip((v - a.min(-1)) / np.maximum(v, 1e-3), 0, 1) * 1.05
    tone = np.array(colorsys.hsv_to_rgb(GOLD_HUE, 1, 1), np.float32)
    gold = v[..., None] * 1.22 * (1 - sat[..., None] * (1 - tone))
    save(Image.fromarray((np.clip(a * (1 - green) + gold * green, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB"),
         ART / "journal-bg.png")


def druki():
    w, h = SHEET
    for n in (1, 2):
        save(fs.torn(fs.paper(w, h, 4100 + n * 37), 40 + n), UI / f"sheet_{n}.png")
    for n in (1, 2, 3):
        save(st.edged(st.bare(*CARD, 4300 + n * 41), 4400 + n * 13, 1.4), UI / f"card_{n}.png")


def stats():
    """Słupki od najniższego do najwyższego na podstawie; najwyższy – zwycięzca – krwisty."""
    g = mp.Ink(64, 64, mp.K84)
    g.rect(6, 54, 52, 6, "flesh")
    g.rect(6, 58, 52, 2, "flesh-dark")
    for x, y, tok, side in ((10, 36, "bone-shade", "flesh"), (24.5, 23, "bone-shade", "flesh"), (39, 7, "alarm", "scab")):
        g.rect(x, y, 12, 53 - y, tok)
        g.rect(x + 8.5, y, 3.5, 53 - y, side)
        g.rect(x, y, 12, 2.4, "bone" if tok != "alarm" else "bone-shade")
    return mp.shaded(g.im, 61)


def creatures():
    """Miniatura bossa głównego (29.12.2026, robocza): bryła i farba figury z sali (three/boss_figures/main), poza ikony
    z three/icons_painted/journal_boss.js. Barwy ekranowe wprost – kamień nie ma shadera stworów. Wymaga THREE_DIR."""
    boss, kit = HERE / "three/boss_figures/main", HERE / "three/bossy/kit"
    sys.path.insert(0, str(kit))
    import toy
    with tempfile.TemporaryDirectory() as tmp:
        fig, raw = Path(tmp) / "fig", Path(tmp) / "raw"
        fig.mkdir()
        shutil.copy(boss / "figure.js", fig / "base.js")
        shutil.copy(HERE / "three/icons_painted/journal_boss.js", fig / "figure.js")
        shutil.copy(boss / "look_toy.json", fig)
        subprocess.run(["node", str(kit / "render.mjs"), str(fig), str(raw)], check=True,
                       env={**os.environ, "THREE_DIR": ip.three_dir()})
        a = toy.frame(str(fig), str(raw), "icon", 0)[::toy.CELL, ::toy.CELL]
    a[..., :3] = np.clip(a[..., :3] * BOSS_GAIN, 0, 255)
    im = Image.fromarray(a.round().astype(np.uint8), "RGBA")
    im = im.crop(im.getbbox())
    print("miniatura", im.size)
    out = Image.new("RGBA", (84, 84))
    out.paste(im, ((84 - im.width) // 2, (84 - im.height) // 2))
    return mp.outlined(out)


def glify():
    save(stats(), ART / "glyph_stats.png")


def stwor():
    save(creatures(), ART / "glyph_creatures.png")


if __name__ == "__main__":
    for what in sys.argv[1:] or ("tlo", "druki", "glify", "stwor"):
        {"tlo": tlo, "druki": druki, "glify": glify, "stwor": stwor}[what]()
