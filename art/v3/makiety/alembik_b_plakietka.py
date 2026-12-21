#!/usr/bin/env python3
"""Makieta Alembiku (b): plakietka ceny zamkniętej przegrody (Grafik, 21.12.2026) – tylko obraz.

Plakietka przestaje być pływającym panelem UI nad ladą – staje się częścią drzwiczek z ilustracji:
  B1 Żelazna zawieszka – kuta tabliczka na dwóch ogniwach, wisi z kołatki; ikona Dusz + cena wybite w żelazie.
     Najechanie: tabliczka unosi się i prostuje, wybite znaki jaśnieją, pod ceną OTWÓRZ.
  B2 Lakowa pieczęć – pieczęć z laku zalewa zaczep łańcucha nad kołatką, z niej dwie wstęgi; cena odciśnięta
     w laku. Nie stać – lak zaschnięty, ciemny, cena `alarm`; najechanie – pieczęć pęka (rysa), OTWÓRZ na wstędze.
  B3 Wykuty kartusz – płyta wpuszczona w nadproże nad drzwiczkami, cena wykuta w kamieniu. Stać – rowki
     wypełnione jasnym pyłem kości; nie stać – rdza (`scab`) i cena `alarm`; najechanie – rowki `bone`, OTWÓRZ.
Stany: nie stać / stać / najechanie. Kolory napisów – tokeny UI (bone, bone-shade, alarm, flesh-dark).

Uruchom: python3 art/v3/makiety/alembik_b_plakietka.py <src> <out>
Wynik: <out>/b_arkusz.png, b_B1_ekran.png, b_B1_ekran_hover.png … B3
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import alembik_wspolne as W  # noqa: E402
import alembik_a_naczynie as A  # noqa: E402

T = W.TOK
OUT = (12, 11, 14)
IRON = (58, 56, 68)
STONE = (46, 44, 54)
PRICE = {"l": 150, "r": 300}


def ring_pt(key):
    s = W.SLOT_SRC[key]
    x, y = s["pos"]
    return x + s["ring_center"][0] * W.K, y + s["ring_center"][1] * W.K


def hanger_pt(key):
    s = W.SLOT_SRC[key]
    x, y = s["pos"]
    return x + s["ring_top"][0] * W.K, y + s["ring_top"][1] * W.K


def price_row(img, cx, cy, price, col, icon_f=1.0, size=24, gap=6):
    ic = W.soul_icon(1)
    if icon_f != 1.0:
        ic = W.tint(ic, icon_f)
    s = str(price)
    w = ic.width + gap + W.tw(s, size)
    x0 = round(cx - w / 2)
    img.alpha_composite(ic, (x0, round(cy - ic.height / 2)))
    W.text(img, (x0 + ic.width + gap, round(cy) + 1), s, size, col, anchor="lm")
    return x0, w


# ------------------------------------------------------------------ B1 żelazna zawieszka
def b1(screen, key, state):
    rx, ry = ring_pt(key)
    hot = state == "hover"
    ok = state != "poor"
    w, h = 124, (70 if hot else 46)
    ink = W.Ink(w + 16, h + 40, B=4, seed=21)
    cx = (w + 16) / 8
    # dwa ogniwa
    for i, yy in enumerate((1.6, 4.0)):
        ink.paint(ink.ring(cx, yy, 0.9 if i == 0 else 0.6, 1.5, 0.5), (74, 72, 84))
    top = 5.6
    plate = ink.poly([(2, top + 0.6), (w / 4 + 2, top), (w / 4 + 2.2, top + h / 4), (2.2, top + h / 4 + 0.4)])
    ink.paint(ink.outline(plate, 0.8), OUT, 0.9)
    ink.paint(plate, ink.shade(IRON, 0.5, 1.05, cx=cx, cy=top + h / 8, rx=w / 6, ry=h / 4))
    ink.paint(np.clip(plate - ink.shift(plate, 0.7, 0.7), 0, 1), (100, 98, 112), 0.6 if hot else 0.35)  # krawędź
    ink.paint(np.clip(plate - ink.shift(plate, -0.7, -0.7), 0, 1), (8, 8, 10), 0.6)
    # nity i rdza
    for nx in (4.2, w / 4 - 0.2):
        ink.paint(ink.ellipse(nx, top + 2.0, 0.7, 0.7), (110, 106, 118))
    ink.paint(ink.soft(w / 4 - 4, top + h / 4 - 1, 5, 2.5, 1) * plate, (90, 34, 30), 0.6)
    ink.paint(ink.soft(5, top + h / 4 - 0.5, 3, 1.5, 1) * plate, (90, 34, 30), 0.5)
    im, G = ink.render()
    py = top * 4
    # napisy wybite (ciemny rowek + jasna krawędź) – UI font
    col = T["bone"] if hot else (T["bone_shade"] if ok else T["alarm"])
    cxp = im.width / 2
    cyp = py + 23
    tmp = Image.new("RGBA", im.size)
    for dx, dy, c in ((-1, -1, (8, 8, 10)), (1, 1, (96, 94, 108))):
        price_row(tmp, cxp + dx, cyp + dy, PRICE[key], c + (255,), 0.0)
    price_row(tmp, cxp, cyp, PRICE[key], col, 1.0 if ok else 0.55)
    if hot:
        W.text(tmp, (round(cxp) + 1, round(py + 52) + 1), "OTWÓRZ", 16, (8, 8, 10))
        W.text(tmp, (round(cxp), round(py + 52)), "OTWÓRZ", 16, T["bone"])
    im.alpha_composite(tmp)
    if not hot:
        im = im.rotate(-3.5, resample=Image.BICUBIC, center=(im.width / 2, 4))
    ybase = ry + 16 - (4 if hot else 0)  # ogniwa zaczepione o dolny łuk kołatki
    screen.alpha_composite(im, (round(rx - im.width / 2), round(ybase)))
    return screen


# ------------------------------------------------------------------ B2 lakowa pieczęć
def b2(screen, key, state):
    hx, hy = hanger_pt(key)
    hot = state == "hover"
    ok = state != "poor"
    ink = W.Ink(168, 168, B=4, seed=22)
    c = 21.0
    wax_c = (120, 22, 24) if ok else (84, 22, 26)
    # wstęgi (za pieczęcią)
    for sgn in (-1, 1):
        tail = ink.poly([(c + sgn * 2.0, c), (c + sgn * 6.5, c + 2), (c + sgn * 9.5, c + 19.5), (c + sgn * 6.8, c + 18.0),
                         (c + sgn * 5.2, c + 20.5), (c + sgn * 3.0, c + 4)])
        ink.paint(ink.outline(tail, 0.6), OUT, 0.8)
        ink.paint(tail, ink.vgrad((72, 30, 34), (34, 16, 20), c, c + 20))
        ink.paint(ink.line([(c + sgn * 4.2, c + 3), (c + sgn * 7.2, c + 18.5)], 0.35), (98, 46, 48), 0.6)
    # kropla laku: nieregularny brzeg
    ang = np.arctan2(ink.Y - c, ink.X - c)
    r = np.sqrt((ink.X - c) ** 2 + (ink.Y - c) ** 2)
    edge = 10.2 + 0.9 * np.sin(ang * 5 + 0.7) + 0.6 * np.sin(ang * 9 + 2.1) + 0.5 * np.sin(ang * 13)
    blob = (r <= edge).astype(np.float32)
    drip = np.clip(ink.ellipse(c + 6.5, c + 9.5, 1.2, 2.6) + ink.ellipse(c - 4.0, c + 10.5, 0.9, 1.8), 0, 1)
    blob = np.clip(blob + drip, 0, 1)
    ink.paint(ink.outline(blob, 0.8), OUT, 0.9)
    ink.paint(blob, ink.shade(wax_c, 0.45, 1.05 if ok else 0.85, cx=c, cy=c, rx=12, ry=12))
    # wyniesiony rant odcisku
    ink.paint(ink.ring(c, c, 7.6, 7.6, 1.0), np.asarray(wax_c) * (1.35 if ok else 1.1), 0.9)
    ink.paint(ink.ring(c + 0.4, c + 0.4, 6.8, 6.8, 0.5), np.asarray(wax_c) * 0.45, 0.8)
    ink.paint(ink.ellipse(c - 5.0, c - 5.5, 2.0, 1.0), (190, 80, 74) if ok else (110, 60, 60), 0.45)
    if hot:  # rysa
        ink.paint(ink.line([(c - 9.0, c - 3.0), (c - 4.0, c - 1.0), (c - 1.5, c + 2.5), (c + 3.0, c + 3.2),
                            (c + 9.4, c + 7.4)], 0.55), (24, 6, 8), 0.95)
    if not ok:  # zaschnięty – spękania i matowienie
        ink.paint(ink.line([(c - 8.0, c + 4.0), (c - 5.0, c + 5.5)], 0.4), (20, 8, 10), 0.8)
        ink.paint(ink.line([(c + 6.0, c - 7.0), (c + 4.0, c - 4.5)], 0.4), (20, 8, 10), 0.8)
    im, G = ink.render()
    sh = W.tint(im, 0.0, 0.45)
    # odcisk: ikona + cena
    mid = c * 4
    col = T["bone"] if hot else (T["bone_shade"] if ok else T["alarm"])
    ic = W.soul_icon(1)
    ic = W.tint(ic, 0.9 if ok else 0.5)
    im.alpha_composite(ic, (round(mid - ic.width / 2), round(mid - 26)))
    W.text(im, (round(mid), round(mid + 14)), str(PRICE[key]), 24, col, outline=(22, 6, 8), ow=2)
    if hot:
        W.text(im, (round(mid) + 2, round(mid + 72) + 2), "OTWÓRZ", 16, (20, 14, 14))
        W.text(im, (round(mid), round(mid + 72)), "OTWÓRZ", 16, T["bone"])
    if hot:
        screen.alpha_composite(sh, (round(hx - mid + 5), round(hy + 6 - mid + 8)))
    lift = -5 if hot else 0
    screen.alpha_composite(im, (round(hx - mid), round(hy + 6 - mid + lift)))
    return screen


# ------------------------------------------------------------------ B3 wykuty kartusz
def b3(screen, key, state):
    x, y, w, h = W.SLOT[key]
    hot = state == "hover"
    ok = state != "poor"
    cw, ch = 148, 38
    ink = W.Ink(cw + 12, ch + 12, B=3, seed=23)
    L, Tt, R, Bm = 2, 2, (cw + 6) / 3, (ch + 6) / 3
    q = 2.2
    plate = ink.poly([(L + q, Tt), (R - q, Tt), (R, Tt + q), (R, Bm - q), (R - q, Bm), (L + q, Bm), (L, Bm - q),
                      (L, Tt + q)])
    ink.paint(plate, ink.shade(STONE, 0.6, 0.95, cx=(L + R) / 2, cy=(Tt + Bm) / 2, rx=40, ry=12))
    # wpuszczenie: ciemny rant górą-lewo, jasny dołem-prawo (światło z lewej-góry)
    ink.paint(np.clip(plate - ink.shift(plate, 0.9, 0.9), 0, 1), (14, 13, 17), 0.85)
    ink.paint(np.clip(plate - ink.shift(plate, -0.8, -0.8), 0, 1), (78, 74, 88), 0.6)
    for k in range(14):  # ziarno kamienia
        gx, gy = (k * 7.3) % (R - L - 4) + L + 2, (k * 3.7) % (Bm - Tt - 3) + Tt + 1.5
        ink.paint(ink.ellipse(gx, gy, 0.5, 0.4) * plate, (30, 29, 36), 0.6)
    # pęknięcia, kurz, rdza
    ink.paint(ink.line([(R - 6, Tt), (R - 7.5, Tt + 3.5), (R - 6.8, Tt + 6)], 0.35), (14, 13, 17), 0.8)
    if not ok:
        ink.paint(ink.soft(L + 8, Bm - 1, 10, 3, 1) * plate, (86, 26, 28), 0.7)
        ink.paint(ink.rect(L + 12, Bm - 1, L + 12.8, Bm + 2.5), (86, 26, 28), 0.7)  # zaciek
    im, G = ink.render(blur=0.8)
    mx, my = im.width / 2, im.height / 2 + 1
    fill = T["bone"] if hot else (T["bone_shade"] if ok else T["alarm"])
    groove = (10, 9, 12)
    lip = (88, 84, 98)
    ic = W.soul_icon(1)
    s = str(PRICE[key])
    wtot = ic.width + 8 + W.tw(s, 24)
    x0 = round(mx - wtot / 2)
    W.text(im, (x0 + ic.width + 8 - 1, round(my) - 1), s, 24, groove, anchor="lm")
    W.text(im, (x0 + ic.width + 8 + 1, round(my) + 1), s, 24, lip, anchor="lm")
    W.text(im, (x0 + ic.width + 8, round(my)), s, 24, fill, anchor="lm")
    im.alpha_composite(W.tint(ic, 0.0, 0.9), (x0 - 1, round(my - ic.height / 2) - 1))
    im.alpha_composite(W.tint(ic, 0.9 if ok else 0.5), (x0, round(my - ic.height / 2)))
    cxs = x + w / 2
    ytop = W.COUNTER_TOP + 14
    screen.alpha_composite(im, (round(cxs - im.width / 2), round(ytop)))
    if hot:  # OTWÓRZ wykute w drzwiczkach pod kartuszem
        oy = round(ytop + im.height + 16)
        W.text(screen, (round(cxs) - 1, oy - 1), "OTWÓRZ", 16, groove)
        W.text(screen, (round(cxs) + 1, oy + 1), "OTWÓRZ", 16, lip)
        W.text(screen, (round(cxs), oy), "OTWÓRZ", 16, T["bone"])
    return screen


DESIGNS = {"B1": ("ŻELAZNA ZAWIESZKA", b1), "B2": ("LAKOWA PIECZĘĆ", b2), "B3": ("WYKUTY KARTUSZ", b3)}
STATES = (("poor", "NIE STAĆ"), ("ok", "STAĆ"), ("hover", "NAJECHANIE"))


def screen_for(src, kind, left_state, right_state):
    scr = W.base_screen(src, {"l": "locked", "c": "work", "r": "locked"})
    scr = A.place(scr, "c", "A1", 0.6, False)
    fn = DESIGNS[kind][1]
    scr = fn(scr, "l", left_state)
    scr = fn(scr, "r", right_state)
    return scr


def main(src, out):
    os.makedirs(out, exist_ok=True)
    cells = []
    for kind, (name, _) in DESIGNS.items():
        for st, lab in STATES:
            scr = screen_for(src, kind, st, "poor")
            cells.append(("%s %s · %s" % (kind, name, lab), W.zoom(scr, (232, 676, 508, 956), 2)))
        screen_for(src, kind, "ok", "poor").convert("RGB").save(os.path.join(out, "b_%s_ekran.png" % kind))
        screen_for(src, kind, "hover", "poor").convert("RGB").save(os.path.join(out, "b_%s_ekran_hover.png" % kind))
    W.sheet(cells, 3, "(B) PLAKIETKA CENY ZAMKNIĘTEJ PRZEGRODY · ×2").convert("RGB").save(
        os.path.join(out, "b_arkusz.png"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
