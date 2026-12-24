#!/usr/bin/env python3
"""Grafiki ekranu „kurs udziałów” (propozycja, v2 24.12.2026; scripts/ui/share_track_screen.gd). ROBOCZE (`placeholder`).
Papier i brzegi z firm_sheet (te same druki firmy), bez tekstów – napisy rysuje gra.

  share_board.png          1920×1080 jeden druk na cały ekran (pasek firmy, linie marginesu, oderwana góra i dół)
  share_grid.png           1600×1200 papier milimetrowy pola wykresu – kafel bez szwu w obu osiach, jedzie z linią
  share_slip_{1,2,3}.png   168×240   karteczka kamienia milowego
  share_card.png           560×350   karta-druk wskazanego kamienia (pole ikony, kreska działu, pole pieczątki)
  share_quote.png          470×170   kwit z bieżącym kursem (tylko wariant B)
  share_pin.png, share_pen.png       z renderu three.js (art/v3/three/share_track/render.mjs)

Uruchom: python3 art/v3/gen_share_track.py [board grid slip card quote props]
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

import firm_sheet as fs
import gen_level_orders as lo
import gen_work_form as wf

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/share_track"
RAW = Path(__file__).resolve().parent / "src/share_track"
BOARD, GRID, SLIP, CARD, QUOTE = (1920, 1080), (1600, 1200), (168, 240), (560, 350), (470, 170)
CELL = 8  # kratka milimetrowa; grubsza linia co 5 kratek
BAND = (32, 62)  # ShareTrackScreen.BAND_DY
CARD_ICON = (30, 72, 180, 222)  # ShareTrackCard.ICON
CARD_FIELD = (366, 248, 532, 328)  # ShareTrackCard.STAMP
WEAR = 0.26  # przetarcia czerwonego paska – jak na arkuszach Maszyn i perków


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


def board():
    w, h = BOARD
    was = wf.Form.BAND
    wf.Form.BAND = BAND
    img = fs.paper(w, h, 619)
    wf.Form.BAND = was
    save(lo.torn_ends(img, 61, 0.45), "share_board")


def grid():
    w, h = GRID
    pw = wf.pw
    noise = pw.pnoise
    pw.pnoise = lambda hh, ww, sigma, seed, wrap_x=True: noise(hh, ww, sigma, seed, True)  # okresowy także w poziomie
    rgb = pw.paper_rgb(h, w, h, 633, **wf.pc.PAPER, stain_k=0.5, fib_k=0.55, blot=(44.0, 40.0))
    ink = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(ink)
    for step, alpha in ((CELL, 80), (CELL * 5, 190)):
        for x in range(0, w, step):
            d.line([(x, 0), (x, h)], fill=alpha)
        for y in range(0, h, step):
            d.line([(0, y), (w, y)], fill=alpha)
    k = np.asarray(ink) / 255 * np.clip(0.55 + 0.6 * pw.pnoise(h, w, 2.0, 640), 0, 1)
    pw.pnoise = noise
    rgb = rgb + (np.array(fs.RULE, float) - rgb) * k[..., None]
    save(Image.fromarray(np.clip(rgb + 0.5, 0, 255).astype(np.uint8), "RGB"), "share_grid")


def slip():
    w, h = SLIP
    for k in (1, 2, 3):
        def ink(d):
            fs.rule(d, 12, w - 13, 192)
        save(edged(fs.printed(bare(w, h, 660 + k * 5), 690 + k, ink), 700 + k), f"share_slip_{k}")


def card():
    w, h = CARD

    def ink(d):
        fs.rule(d, 28, w - 22, 236)
        d.rectangle(CARD_ICON, outline=fs.PRINT + (210,), width=2)
        fs.field(d, *CARD_FIELD)
    save(lo.torn_ends(fs.printed(fs.paper(w, h, 721), 735, ink), 64, 0.45), "share_card")


def quote():
    w, h = QUOTE
    img = fs.printed(fs.paper(w, h, 742), 750, lambda d: d.line([(270, 66), (270, h - 34)],
        fill=fs.PRINT + (170,), width=1))
    save(lo.torn_ends(img, 65, 0.45), "share_quote")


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
    wf.Form.WEAR = WEAR
    OUT.mkdir(parents=True, exist_ok=True)
    for n in sys.argv[1:] or ["board", "grid", "slip", "card", "quote", "props"]:
        globals()[n]()
