#!/usr/bin/env python3
"""Ekran PODSUMOWANIA (22.12.2026, Grafik) – robocze grafiki: tła, druk raportu, pieczątka rekordu, przycisk DALEJ.

ROBOCZE (status `placeholder`) – docelowo grafika autora.
  bg      assets/sprites/v3/summary/summary-bg-{win,fail}.png  960×540 – TYMCZASOWO ilustracje postaci autora, odbite
          (postać w lewej, odsłoniętej części ekranu), rozmyte i przyciemnione; docelowo dyrektor działu.
  report  assets/ui/form/form_report.png  800×830 RGBA – druk raportu: papier i pasek jak druki Ocalonego
          (gen_work_form.Form), pasek PREMIA, linijki, przerywane pole pieczątki. Teksty rysuje gra.
  best    assets/ui/stamp/record_stamp_{en,pl}.png – „BEST” / „REKORD”, tusz i ramka jak undevil_stamp.
  next    assets/ui/next/next_*.png – trzy warianty wspólnego przycisku DALEJ (NextButton); pixel art ×2, tokeny.

Użycie: python3 art/v3/gen_summary_art.py [bg report best next]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[2]


# ---------------------------------------------------------------- tła

BG = {"win": "clockmaker", "fail": "butcher"}


def build_bg() -> None:
    out = ROOT / "assets/sprites/v3/summary"
    out.mkdir(parents=True, exist_ok=True)
    for name, who in BG.items():
        im = Image.open(ROOT / f"assets/sprites/characters/screen/char_screen_{who}.png").convert("RGB")
        im = ImageOps.mirror(im).resize((960, 540), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2.2))
        ImageEnhance.Brightness(im).enhance(0.95).save(out / f"summary-bg-{name}.png", optimize=True)


# ---------------------------------------------------------------- druk raportu

BAND = (248, 274)  # pasek PREMIA (y0, y1) – SummarySheet / LifeSummaryScreen


def build_report() -> None:
    import gen_work_form as wf
    wf.XM = 16  # paski 22…778: równe marginesy; linia marginesu przy samej krawędzi

    class Report(wf.Form):
        TOP = 2  # papier zaczyna się ok. 18 px nad paskiem firmy
        FIELD = (300, 150)

        def __init__(self):
            super().__init__(800, 117, True)
            self.HT, self.HB = 296, 198  # pierwsza linijka wierszy, stopka z polem pieczątki

    form = Report()
    w, h = form.W, 830
    img = form.paper(h)
    ink = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ink)
    x0, x1 = wf.XM + 6, w - 22
    d.rectangle([x0, 146, x1, 147], fill=wf.PRINT + (210,))  # pod czasem zlecenia
    d.rectangle([x0, 150, x1, 150], fill=wf.PRINT + (150,))
    d.rectangle([x0, BAND[0], x1, BAND[1]], fill=wf.PRINT + (235,))
    a = np.asarray(ink.getchannel("A")).astype(float) * (0.72 + 0.4 * wf.pw.pnoise(h, w, 0.8, 131))
    ink.putalpha(Image.fromarray(a.clip(0, 255).astype(np.uint8)))
    img.alpha_composite(ink)
    img.save(ROOT / "assets/ui/form/form_report.png", optimize=True)


# ---------------------------------------------------------------- pieczątka rekordu

def build_best() -> None:
    """Ten sam odcisk co znak firmy (tusz, podwójna ramka, krój szablonowy), inny napis."""
    import gen_undevil_stamp as g
    for loc, word, w, h in (("en", "BEST", 196, 84), ("pl", "REKORD", 252, 84)):
        g.sign_mask = lambda cw, ch, box, t=word: g._text(t, "BlackOpsOne-Regular.ttf", box, cw, ch, 30)
        rgb, a = g.imprint(w, h, (4, 4, w - 4, h - 4), True, 57, g.INK, 0.7)
        g.save(f"record_stamp_{loc}.png", rgb, a)


# ---------------------------------------------------------------- przycisk DALEJ

ARROW = [(0, -3), (0, 3), (12, 3), (12, 9), (22, 0), (12, -9), (12, -3)]  # px grafiki, środek w pionie = 0


def _poly(p, pts) -> np.ndarray:
    im = Image.new("L", (p.w, p.h), 0)
    ImageDraw.Draw(im).polygon(pts, fill=255)
    return np.asarray(im) > 0


def _arrow(p, x, y, k=1.0) -> np.ndarray:
    return _poly(p, [(round(x + a * k), round(y + b * k)) for a, b in ARROW])


def build_next() -> None:
    import gen_char_begin as cb
    from scipy import ndimage
    cb.OUT = str(ROOT / "assets/ui/next")
    Path(cb.OUT).mkdir(parents=True, exist_ok=True)

    def edge(m):
        return m & ~ndimage.binary_erosion(m, border_value=0)

    # 1 odcinek do oderwania: grzbiet z kodem i właściwy odcinek, między nimi perforacja
    H, GW, SW = 52, 34, 152
    holes = [y for y in range(3, H, 6)]
    for part, w, states in (("stub", GW, ("",)), ("slip", SW, ("", "_hover"))):
        for st in states:
            p = cb.Px(w, H)
            yy, xx = np.mgrid[0:H, 0:w]
            m = p.box(0, 0, w, H)
            hx = w - 1 if part == "stub" else 0
            for y in holes:
                m &= ~((np.abs(xx - hx) <= 1) & (np.abs(yy - y) <= 1))
            cb.paper(p, m, 41 if part == "stub" else 43, False)
            if part == "stub":
                rng, y = np.random.default_rng(12), 7
                while y < H - 8:
                    b = int(rng.integers(1, 4))
                    p.rect(8, y, 15, b, "void-deep")
                    y += b + int(rng.integers(1, 3))
            else:
                red = ["blood", "blood", "alarm"] if st else cb.RED[False]
                p.shade(p.box(6, 5, w - 11, 12), 0.35 + 0.6 * cb.noise(w, H, 2, 5), red)
                p.rect(6, 19, w - 11, 1, "flesh")
                p.mask(_arrow(p, w - 34, 34), "blood" if st else "void-deep")
            e = edge(m)
            p.mask(e, "void")
            p.mask(m & ~e & np.roll(e, 1, 0) & (yy < 3), "bone")
            p.save(f"next_{part}{st}.png")

    # 2 emaliowana tabliczka-drogowskaz na żelaznej ramie
    w, H = 196, 56
    for st in ("", "_hover"):
        p = cb.Px(w, H)
        yy, xx = np.mgrid[0:H, 0:w]
        mid = (H - 1) / 2
        m = _poly(p, [(0, 2), (2, 0), (w - 32, 0), (w - 1, mid), (w - 32, H - 1), (2, H - 1), (0, H - 3)])
        n = cb.noise(w, H, 3, 21)
        p.shade(m, 0.2 + 0.5 * n + 0.35 * (1 - yy / H), ["wall-seam", "panel", "panel", "ash-light"])
        rust = cb.noise(w, H, 2.2, 8)
        p.shade(m & (rust > 0.66), (rust - 0.66) * 3, ["scab-deep", "scab-dark", "scab"])
        e = edge(m)
        lit = ndimage.binary_erosion(m, border_value=0)
        p.mask(edge(lit) & (yy < mid), "bone-shade" if st else "flesh-dark")
        p.mask(edge(lit) & (yy >= mid), "iron-shadow")
        en = ndimage.binary_erosion(m, iterations=6, border_value=0)  # emalia
        chip = ndimage.binary_dilation(edge(en), iterations=2) & (cb.noise(w, H, 1.6, 33) > 0.68)
        en &= ~chip
        p.shade(en, 0.35 + 0.6 * cb.noise(w, H, 2.5, 6), ["blood", "blood", "alarm"] if st else cb.RED[False])
        p.mask(edge(en), "void")
        p.mask(edge(ndimage.binary_erosion(m, iterations=9, border_value=0)) & en, "bone-shade")
        p.mask(np.roll(_arrow(p, w - 52, mid), (1, 1), (0, 1)), "void")
        p.mask(_arrow(p, w - 52, mid), "bone" if st else "bone-shade")
        for x, y in ((2, 2), (2, H - 5), (w - 36, 2), (w - 36, H - 5)):
            cb.rivet(p, x, y)
        p.mask(e, "void")
        p.save(f"next_sign{st}.png")

    # 3 sama strzałka w ramce tuszowej na skrawku druku
    w, H = 74, 56
    for st in ("", "_hover"):
        p = cb.Px(w, H)
        yy, xx = np.mgrid[0:H, 0:w]
        m = p.box(0, 0, w, H)
        m &= ~(((yy == 0) | (yy == H - 1)) & (xx % 4 == 1)) & ~(((xx == 0) | (xx == w - 1)) & (yy % 4 == 1))
        cb.paper(p, m, 61, False)
        e = edge(m)
        p.mask(e, "void")
        box, gap = p.box(5, 5, w - 10, H - 10), p.box(7, 7, w - 14, H - 14)
        arr = _arrow(p, 19, (H - 1) / 2, 1.65)
        if st:
            ink = (box & ~arr) & ~(p.box(8, 8, w - 16, H - 16) & ~p.box(9, 9, w - 18, H - 18))
        else:
            ink = (box & ~gap) | (p.box(9, 9, w - 18, H - 18) & ~p.box(10, 10, w - 20, H - 20)) | arr
        worn = cb.noise(w, H, 0.9, 5) * 0.6 + cb.noise(w, H, 5, 9) * 0.4 > 0.71  # niedobity tusz
        p.shade(ink & ~worn, 0.3 + 0.6 * cb.noise(w, H, 2, 3), cb.RED[False])
        p.save(f"next_frame{st}.png")


if __name__ == "__main__":
    for k in sys.argv[1:] or ["bg", "report", "best", "next"]:
        {"bg": build_bg, "report": build_report, "best": build_best, "next": build_next}[k]()
        print("ok", k)
