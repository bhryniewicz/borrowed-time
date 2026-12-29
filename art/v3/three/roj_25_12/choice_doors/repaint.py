#!/usr/bin/env python3
"""Drzwi ekranu „Co dalej?”: przemalowane kolorem drzwi Siarki (deal_hell_door_*), bez jej znaku. python3 repaint.py [OUT]
Drzwi „?”: python3 repaint.py OUT <deal_mystery_door_leaf.png z event_doors/paint.py> – tylko choice_mystery_door_*.
Czerwone drewno i cegła dostają kolor z TINT, stal zostaje, światło (okienko, latarnie) zostaje bursztynowe."""
import sys
from pathlib import Path
import cv2, numpy as np
from PIL import Image
SRC = Path(__file__).resolve().parents[5] / 'assets/sprites/v3/roj'
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else SRC
TINT = {'battle': (.74, .70, .84), 'shop': (1.0, .66, .38), 'mystery': (.74, .56, .90)}  # popielate / ciepłe brązowe / śliwkowe drewno
GAIN = {'battle': .92, 'shop': .98, 'mystery': .94}
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
# Znak Siarki do zamalowania (px pliku): prostokąt na każdej klatce skrzydła i tarcza nad futryną.
FORKS = ((112, 384, 182, 506), (92, 384, 178, 506), (90, 384, 162, 506), (72, 384, 130, 506), (36, 384, 74, 500))
CREST = (424, 14, 500, 124)


def wipe(im, box, thr):
    x0, y0, x1, y1 = box
    rgb = im[y0:y1, x0:x1, :3]
    f = rgb.astype(np.float32); mx = f.max(2); sat = (mx - f.min(2)) / np.maximum(mx, 1)
    m = ((sat < thr) & (im[y0:y1, x0:x1, 3] > 250)).astype(np.uint8)
    m = cv2.dilate(m, np.ones((9, 9), np.uint8))
    big = np.zeros(im.shape[:2], np.uint8); big[y0:y1, x0:x1] = m
    fixed = cv2.inpaint(im[:, :, :3].copy(), big, 5, cv2.INPAINT_TELEA)
    im[:, :, :3] = fixed


def grade(im, kind):
    f = im[:, :, :3].astype(np.float32) / 255; mx, mn = f.max(2), f.min(2); sat = (mx - mn) / np.maximum(mx, .02)
    glow = cv2.GaussianBlur(step(.10, .26, f[:, :, 1]) * step(.6, .78, f[:, :, 0]) * step(.3, .6, sat), (0, 0), 1.2)
    red = step(.22, .55, sat) * (1 - glow)
    new = (mx * GAIN[kind])[..., None] * np.array(TINT[kind], np.float32)
    out = f * (1 - red[..., None]) + new * red[..., None]
    im[:, :, :3] = np.clip(out * 255 + .5, 0, 255).astype(np.uint8)


def load(name): return np.array(Image.open(SRC / name).convert('RGBA'))


MYSTERY = sys.argv[2] if len(sys.argv) > 2 else ''  # skrzydło z „?” (osobna bryła, bez znaku do zamalowania)
leaf, frame = load('deal_hell_door_leaf.png'), load('deal_hell_door_frame.png')
for i, (x0, y0, x1, y1) in enumerate(FORKS): wipe(leaf, (x0 + i * 432, y0, x1 + i * 432, y1), .42)
wipe(frame, CREST, .5)
if MYSTERY: leaf = np.array(Image.open(MYSTERY).convert('RGBA'))
for kind in (['mystery'] if MYSTERY else ['battle', 'shop']):
    for what, src in (('leaf', leaf), ('frame', frame)):
        im = src.copy(); grade(im, kind); Image.fromarray(im).save(OUT / f'choice_{kind}_door_{what}.png', optimize=True)
