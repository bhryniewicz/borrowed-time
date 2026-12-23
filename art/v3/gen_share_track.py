#!/usr/bin/env python3
"""Grafiki ekranu „kurs udziałów” (propozycja, 23.12.2026; scripts/ui/share_track_screen.gd). ROBOCZE (`placeholder`).
Papier i brzegi z firm_sheet (te same druki firmy), bez tekstów – napisy rysuje gra.

  share_sheet_{1,2,3}.png  1180×760  arkusz milimetrowy wykresu (kratka 8 / 40 px, pasek firmy)
  share_slip_{1,2,3}.png   160×224   karteczka kamienia milowego
  share_card.png           600×420   karta-druk wskazanego kamienia (pole ikony, kreski działów, pole pieczątki)
  share_quote.png          470×170   kwit z bieżącym kursem
  share_tape.png           1640×104  taśma dalekopisu – minimapa
  share_stamp_{en,pl}.png  236×62    odcisk APPROVED / ZATWIERDZONO
  share_pin.png, share_pen.png       z renderu three.js (art/v3/three/share_track/render.mjs)

Uruchom: python3 art/v3/gen_share_track.py [sheet slip card quote tape stamp props]
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

import firm_sheet as fs
import gen_level_orders as lo
import gen_undevil_stamp as us

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/share_track"
RAW = Path(__file__).resolve().parent / "src/share_track"
SHEET, SLIP, CARD, QUOTE, TAPE = (1180, 760), (160, 224), (600, 420), (470, 170), (1640, 104)
CELL = 8  # kratka milimetrowa (ShareTrackChart.GRID = 5 kratek)
CARD_ICON = (36, 72, 196, 232)  # ShareTrackCard.ICON
CARD_FIELD = (330, 296, 570, 372)  # ShareTrackCard.STAMP
STAMP = (236, 62)


def save(img, name):
    img.save(OUT / f"{name}.png", optimize=True)
    print(name, img.size)


def bare(w, h, seed):
    """Papier firmy bez paska i linii: drukowany w tym samym rejestrze co firm_sheet."""
    big = fs.paper(w + 60, h + 90, seed)
    return big.crop((38, 58, 38 + w, 58 + h))


def edged(img, seed, r=2.0):
    """Równo ucięty mały druk: nieregularny brzeg i przyciemniona krawędź."""
    w, h = img.size
    xx, yy = lo.grid(w, h)
    d = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
    d = d - 1.0 - r * 2 * (0.6 * lo.noise(w, h, 23, seed) + 0.4 * lo.noise(w, h, 5, seed + 1))
    a = np.asarray(img).astype(np.float32) / 255
    a[..., :3] *= (1 - 0.34 * np.exp(-np.clip(d, 0, None) / 1.6) - 0.10 * np.exp(-np.clip(d, 0, None) / 9))[..., None]
    a[..., 3] = np.clip(d + 0.5, 0, 1)
    return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def sheet():
    w, h = SHEET
    for k in (1, 2, 3):
        def ink(d):
            for x in range(40, w - 20, CELL):
                major = (x - 40) % (CELL * 5) == 0
                d.line([(x, 64), (x, h - 34)], fill=fs.RULE + (235 if major else 105,), width=1)
            for y in range(64, h - 33, CELL):
                major = (y - 64) % (CELL * 5) == 0
                d.line([(40, y), (w - 22, y)], fill=fs.RULE + (235 if major else 105,), width=1)
        img = fs.printed(fs.paper(w, h, 610 + k * 9), 640 + k, ink)
        save(fs.torn(img, 60 + k), f"share_sheet_{k}")


def slip():
    w, h = SLIP
    for k in (1, 2, 3):
        def ink(d):
            fs.rule(d, 12, w - 13, 180)
        save(edged(fs.printed(bare(w, h, 660 + k * 5), 690 + k, ink), 700 + k), f"share_slip_{k}")


def card():
    w, h = CARD

    def ink(d):
        fs.rule(d, 28, w - 22, 250)
        d.rectangle(CARD_ICON, outline=fs.PRINT + (210,), width=2)
        fs.field(d, *CARD_FIELD)
    save(fs.torn(fs.printed(fs.paper(w, h, 721), 735, ink), 64), "share_card")


def quote():
    w, h = QUOTE
    save(fs.torn(fs.printed(fs.paper(w, h, 742), 750, lambda d: d.line([(270, 66), (270, h - 34)],
        fill=fs.PRINT + (170,), width=1)), 65), "share_quote")


def tape():
    w, h = TAPE
    img = edged(bare(w, h, 760), 771, 1.2)
    a = np.asarray(img).astype(np.float32) / 255
    xx, yy = lo.grid(w, h)
    hole = np.minimum(np.hypot((xx - 12) % 24 - 12, yy - 9), np.hypot((xx - 12) % 24 - 12, yy - (h - 10)))
    a[..., 3] *= np.clip(hole - 3.4, 0, 1)  # perforacja prowadząca dalekopisu
    a[..., :3] *= (1 - 0.35 * np.exp(-np.clip(hole - 3.4, 0, None) / 1.3))[..., None]
    save(Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGBA"), "share_tape")


def stamp():
    w, h = STAMP
    for loc, word in (("en", "APPROVED"), ("pl", "ZATWIERDZONO")):
        us.sign_mask = lambda cw, ch, box, t=word: us._text(t, "BlackOpsOne-Regular.ttf", box, cw, ch, 24)
        rgb, a = us.imprint(w, h, (3, 3, w - 3, h - 3), True, 83, us.INK, 0.45)
        save(Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA"),
             f"share_stamp_{loc}")


def prop(name, px, sat, dark):
    """Render three.js → malowany rekwizyt: przygaszona barwa, plamy pędzla, ciemny kontur, kadr do treści."""
    im = np.asarray(Image.open(RAW / f"{name}_raw.png").convert("RGBA")).astype(np.float32) / 255
    a = im[..., 3]
    rgb = im[..., :3] * a[..., None]
    rgb = cv2.bilateralFilter(rgb, 9, 0.12, 7)
    g = rgb.mean(-1, keepdims=True)
    rgb = np.clip(g + (rgb - g) * sat, 0, 1) ** dark
    ys, xs = np.nonzero(a > 0.05)
    m = 22
    x0, x1, y0, y1 = xs.min() - m, xs.max() + m, ys.min() - m, ys.max() + m
    pad = lambda q: np.pad(q, ((40, 40), (40, 40)) + ((0, 0),) * (q.ndim - 2))[y0 + 40:y1 + 40, x0 + 40:x1 + 40]
    rgb, a = pad(rgb), pad(a)
    k = max(a.shape) / px
    line = cv2.GaussianBlur(cv2.dilate(a, np.ones((3, 3)), iterations=int(round(1.4 * k))), (0, 0), 0.5 * k)
    out = np.dstack([rgb + (1 - a)[..., None] * np.array([0.05, 0.045, 0.06]), np.maximum(a, line)])
    size = (round(a.shape[1] / k), round(a.shape[0] / k))
    img = Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").resize(size, Image.LANCZOS)
    save(img, f"share_{name}")
    b = np.asarray(img)[..., 3] > 128
    yy, xx = np.nonzero(b)
    i = np.argmax(-yy - xx) if name == "pen" else np.argmax(yy - xx)
    print("  czubek:", xx[i], yy[i])


def props():
    prop("pin", 46, 0.8, 1.35)
    prop("pen", 300, 0.8, 1.2)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for n in sys.argv[1:] or ["sheet", "slip", "card", "quote", "tape", "stamp", "props"]:
        globals()[n]()
