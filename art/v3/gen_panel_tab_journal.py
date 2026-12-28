#!/usr/bin/env python3
"""Ikona zakładki DZIENNIK prawego panelu (28.12.2026) – ten sam proces co MASZYNY i ALEMBIK: arkusz generatora
(`perk_icons_wzorzec.png`, księga – ten sam arkusz co worek SKLEPU) → klasy waloru i siatka z gen_panel_tab_mono.py →
brzeg od światła jak w gen_side_panel_tabs.py (`-stone`). Krzyż z okładki zastępuje etykieta z dwiema liniami pisma:
to księga firmowa, a nie modlitewnik (i nie perk „mercy ledger”).

Stany: `` (kolorowana przez TabSignal), `-lit`, `-dim`, `-off`, `-stone`. „Coś nowego” = złoto z TabSignal.KIND
(rampa Pal.VOID, GOLD_DARK, GOLD, BONE, poświata GOLD) – bez osobnego pliku, jak pozostałe zakładki.
Pisze tylko tab-journal*.png. Użycie: python3 art/v3/gen_panel_tab_journal.py [katalog]
"""
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import gen_panel_tab_mono as mono

CELL = (5 * 312, 416, 6 * 312, 832)  # księga w arkuszu 8 × 4
BOX = (57, 64)
PCT = (17, 36, 90)  # percentyle: cień / ton / światło / blik
SS = 4  # nadpróbkowanie rysunku etykiety
# układ okładki (px wycinka): lewy górny róg ramki, wektor wzdłuż góry i wzdłuż grzbietu
O, U, V = np.array((80, 125)), np.array((115, -27)), np.array((57, 133))
COVER, INK, PAPER = (116, 56, 66), (22, 20, 32), (206, 188, 160)


def quad(s0: float, t0: float, s1: float, t1: float) -> list:
    return [tuple((O + U * s + V * t) * SS) for s, t in ((s0, t0), (s1, t0), (s1, t1), (s0, t1))]


def source() -> Image.Image:
    im = Image.open(mono.SRC / "perk_icons_wzorzec.png").convert("RGB").crop(CELL)
    big = im.resize((im.width * SS, im.height * SS), Image.BICUBIC)
    d = ImageDraw.Draw(big)
    # gładka okładka: bez krzyża i cienkiej ramki (w tej skali rozpadała się na plamy); metalowe narożniki zostają
    for q in ((-0.04, -0.03, 0.70, 1.03), (0.60, 0.17, 1.03, 0.76), (0.60, 0.70, 0.80, 0.98)):
        d.polygon(quad(*q), fill=COVER)
    label = quad(0.17, 0.17, 0.85, 0.66)
    d.polygon(label, fill=PAPER)
    d.line(label + label[:2], fill=INK, width=5 * SS, joint="curve")
    for t, s1 in ((0.34, 0.72), (0.49, 0.60)):
        a, b = (O + U * 0.30 + V * t) * SS, (O + U * s1 + V * t) * SS
        d.line([tuple(a), tuple(b)], fill=INK, width=5 * SS)
    return big.resize(im.size, Image.BOX)


def stone(im: Image.Image) -> Image.Image:
    """Spoczynek: jasne bryły z brzegiem od góry i lewej – 1 px `flesh`, 2. px `flesh-dark`."""
    a = np.array(im)
    c = {n: np.array(mono.rgba(n)[:3]) for n in ("ash-light", "void-deep", "flesh", "flesh-dark")}
    body = (a[..., :3] == c["ash-light"]).all(-1) & (a[..., 3] > 0)
    dark = (a[..., :3] == c["void-deep"]).all(-1) | (a[..., 3] == 0)
    rim, second = np.zeros_like(body), np.zeros_like(body)
    for step in ((1, 0), (0, 1), (1, 1)):
        rim |= np.roll(dark, step, (0, 1))
    for step in ((1, 0), (0, 1), (1, 1)):
        second |= np.roll(rim & body, step, (0, 1))
    a[body & second, :3] = c["flesh-dark"]
    a[body & rim, :3] = c["flesh"]
    return Image.fromarray(a)


def main() -> None:
    mono.OUT.mkdir(parents=True, exist_ok=True)
    mono.CONTOUR_W = 1.25  # księga ma gęsty kontur grzbietu i kartek – przy 1,7 zlewał się w czarną plamę
    with tempfile.TemporaryDirectory() as tmp:
        p = Path(tmp) / "ksiega.png"
        source().save(p)
        g = mono.grid(mono.classes(str(p), 1, 1, (0, 0), PCT), BOX)
    for st in mono.STATES:
        mono.paint(g, st, False).save(mono.OUT / f"tab-journal{st}.png")
    stone(mono.paint(g, "", False)).save(mono.OUT / "tab-journal-stone.png")
    ys, xs = np.nonzero(g)
    print("journal: środek x", round(xs.mean() + 0.5, 1), "znak", np.ptp(xs) + 1, "×", np.ptp(ys) + 1, "pole", (g > 0).sum())


if __name__ == "__main__":
    main()
