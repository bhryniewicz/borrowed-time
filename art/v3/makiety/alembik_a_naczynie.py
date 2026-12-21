#!/usr/bin/env python3
"""Makieta Alembiku (a): JEDNA specjalna grafika „destylowanego Ocalonego” w przegrodzie zamiast ilustracji ofiary
(Grafik, 21.12.2026) – tylko obraz, nic w grze się nie zmienia.

Trzy propozycje (każda: trwa – postęp w samej grafice + mały licznik; gotowe – świeci, do zebrania):
  A1 Zalakowany słój – zielony płyn podnosi się w słoju (poziom = postęp, kreski miary na szkle), na dnie zwinięta
     dusza; licznik na papierowej etykiecie przewiązanej sznurkiem. Gotowe: słój pełny, dusza jasna, etykieta = wynik.
  A2 Relikwiarz-klatka – żelazna gotycka klatka na łańcuchu z nadproża przegrody; w środku płomień duszy rośnie
     z iskry (postęp), na stopie sześć nitów zapala się po kolei; licznik na żelaznej tabliczce stopy.
  A3 Całun – zawinięty w płótno kokon na haku; płótno nasiąka zielenią od dołu (linia = postęp); licznik na
     drewnianej zawieszce przy sznurze. Gotowe: światło sączy się szwami między pasami płótna.
Światło: tylko to, co już jest w przegrodzie (zielone palenisko) – obiekty dostają zielone obrzeże od dołu/tyłu,
emisja treści przycięta do przegrody (bez nowych lamp, bez dodatkowych kolb).

Uruchom: python3 art/v3/makiety/alembik_a_naczynie.py <src> <out>   (src – zrzuty sondy: bg.png, three.png)
Wynik: <out>/a_arkusz.png, a_A1_ekran.png … a_A3_ekran.png
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import alembik_wspolne as W  # noqa: E402

T = W.TOK
GLASS = (22, 30, 27)
LIQ_LO, LIQ_MID, LIQ_HI = (34, 92, 42), (78, 162, 70), (150, 226, 122)
SOUL, SOUL_CORE = (196, 228, 186), (236, 248, 226)
WAX, WAX_DK = (118, 24, 27), (58, 16, 20)
PAPER, PAPER_DK = (120, 100, 90), (66, 52, 50)
IRON, IRON_DK = (64, 62, 74), (20, 19, 24)
LINEN, LINEN_DK = (118, 108, 102), (52, 46, 50)
RIM = (70, 150, 66)  # zielone obrzeże od paleniska
OUT = (12, 11, 14)


def soul(ink, cx, cy, s, bright):
    """Dusza: zwinięta kropla z ogonkiem w górę (bez twarzy)."""
    body = ink.ellipse(cx, cy, 3.3 * s, 3.1 * s)
    tip = ink.poly([(cx - 3.1 * s, cy - 0.6 * s), (cx - 1.6 * s, cy - 4.6 * s), (cx + 0.4 * s, cy - 7.6 * s),
                    (cx + 1.6 * s, cy - 9.0 * s), (cx + 1.9 * s, cy - 6.4 * s), (cx + 3.2 * s, cy - 2.8 * s),
                    (cx + 3.2 * s, cy - 0.6 * s)])
    m = np.clip(body + tip, 0, 1)
    col = np.asarray(LIQ_MID, np.float32) * (1 - bright) + np.asarray(SOUL, np.float32) * bright
    ink.paint(m, col, 0.55 + 0.45 * bright)
    ink.paint(ink.ellipse(cx - 0.6 * s, cy + 0.2 * s, 1.4 * s, 1.6 * s), SOUL_CORE, 0.25 + 0.75 * bright)
    ink.emit(ink.soft(cx, cy - 1, 7 * s, 8 * s, 1.5), LIQ_HI, 0.25 + 0.6 * bright)


# ------------------------------------------------------------------ A1 słój
def jar(p, ready):
    ink = W.Ink(140, 188, B=4, seed=11)
    cx = 17.5
    x0, x1, y0, y1 = 3.0, 32.0, 12.0, 46.0
    body = ink.rrect(x0, y0, x1, y1, 6.5)
    neck = ink.rect(9.5, 6.5, 25.5, 13.5)
    lip = ink.rrect(8.0, 5.0, 27.0, 8.5, 1.2)
    glass = np.clip(body + neck, 0, 1)
    ink.paint(ink.outline(np.clip(glass + lip, 0, 1), 0.8), OUT, 0.9)
    # szkło: przyciemnione wnętrze przegrody
    ink.paint(glass, GLASS, 0.62)
    # płyn
    inner = ink.rrect(x0 + 1.4, y0 + 1.4, x1 - 1.4, y1 - 1.2, 5.2)
    lvl = (y1 - 1.2) - p * ((y1 - 1.2) - (y0 + 2.0))
    liq = inner * (ink.Y >= lvl)
    col = ink.vgrad(LIQ_HI if ready else LIQ_MID, LIQ_MID if ready else LIQ_LO, lvl, y1)
    ink.paint(liq, col, 0.92)
    ink.paint(inner * (np.abs(ink.Y - lvl - 0.5) < 0.6), LIQ_HI, 0.85)  # menisk
    ink.emit(liq * ink.soft(cx, y1 - 6, 18, 16, 1.0), LIQ_MID, 0.35)
    if ready:
        ink.emit(ink.soft(cx, 30, 26, 30, 1.2), LIQ_MID, 0.9)
        ink.paint(np.clip(glass - ink.shift(glass, 0.9, 0.9), 0, 1), LIQ_HI, 0.6)
    # dusza na dnie, bąbelki
    soul(ink, cx - 1, y1 - 7.5, 1.05, 1.0 if ready else 0.25 + 0.55 * p)
    for bx, by in ((10, 40), (24, 36), (21, 30), (12, 26)):
        if by > lvl + 1:
            ink.paint(ink.ring(bx, by, 0.9, 0.9, 0.45), LIQ_HI, 0.8)
    # kreski miary (prawa strona)
    for k in range(1, 5):
        yy = y1 - 1.2 - k * ((y1 - y0 - 3.2) / 5)
        ink.paint(ink.rect(x1 - 4.2, yy, x1 - 2.2, yy + 0.5), (170, 200, 170), 0.45)
    # odblaski szkła (lewa) i zielone obrzeże (prawa-dół)
    ink.paint(body * ink.rect(x0 + 1.6, y0 + 4, x0 + 2.6, y1 - 6), (210, 214, 214), 0.30)
    ink.paint(ink.rect(11, 7.5, 12, 12.5), (210, 214, 214), 0.25)
    rim = np.clip(glass - ink.shift(glass, -0.9, -0.9), 0, 1)
    ink.paint(rim, RIM, 0.55)
    # lak: czapa z zaciekami
    wax = np.clip(ink.ellipse(cx, 4.6, 10.5, 4.0) * (ink.Y > 1.0) + ink.rrect(7.0, 3.5, 28.0, 9.5, 1.5)
                  + ink.ellipse(10.2, 10.0, 1.1, 2.4) + ink.ellipse(19.5, 10.8, 1.0, 3.0)
                  + ink.ellipse(25.6, 10.0, 0.9, 2.0), 0, 1)
    ink.paint(ink.outline(wax, 0.7), OUT, 0.8)
    ink.paint(wax, ink.shade(WAX, 0.4, 0.95, cx=cx, cy=6, rx=11, ry=6))
    ink.paint(ink.ellipse(12.0, 3.0, 2.2, 0.7), (160, 58, 54), 0.45)
    ink.paint(np.clip(wax - ink.shift(wax, -0.7, -0.7), 0, 1), RIM, 0.35)
    ink.paint(ink.ring(cx, 5.2, 3.2, 2.4, 0.7), WAX_DK, 0.7)  # odcisk pieczęci
    # sznurek
    ink.paint(ink.line([(9.2, 11.4), (cx, 12.2), (25.8, 11.4)], 0.9), (122, 98, 90))
    ink.paint(ink.line([(cx + 1, 12.2), (cx + 2.5, 15.2)], 0.8), (122, 98, 90))
    # etykieta (górna część brzuśca – płyn dochodzi do niej na końcu)
    lab = ink.poly([(6.0, 15.2), (29.2, 14.6), (29.6, 22.6), (6.2, 23.2)])
    ink.paint(ink.outline(lab, 0.6), OUT, 0.7)
    ink.paint(lab, ink.vgrad(PAPER, PAPER_DK, 15, 24) * (1.12 if ready else 1.0))
    ink.paint(lab * ink.rect(6, 22.2, 30, 24), PAPER_DK, 0.6)
    ink.paint(lab * ink.rect(6, 21.6, 30, 24), RIM, 0.25 + (0.35 if ready else 0.0))  # światło płynu od dołu
    ink.paint(lab * ((ink.X - 6.5) ** 2 + (ink.Y - 15.5) ** 2 < 2.2), PAPER_DK, 0.8)  # urwany róg
    out = ink.render()
    return out, {"label": (17.6 * 4, 18.9 * 4), "foot": 46 * 4}


# ------------------------------------------------------------------ A2 relikwiarz-klatka
def cage(p, ready):
    ink = W.Ink(132, 200, B=4, seed=12)
    cx = 16.5
    # łańcuch z nadproża
    for i in range(4):
        y = 1.0 + i * 2.2
        ink.paint(ink.ring(cx, y + 1, 0.9 if i % 2 else 0.5, 1.2, 0.45), IRON, 1.0)
    top, base = 12.0, 40.0
    # łuk gotycki (dach) z kulą
    roof = ink.poly([(cx, top - 3.5), (cx + 10.5, top + 4.5), (cx + 10.5, top + 6.0), (cx - 10.5, top + 6.0),
                     (cx - 10.5, top + 4.5)])
    finial = ink.ellipse(cx, top - 3.8, 1.4, 1.4)
    # pręty
    bars = np.zeros_like(ink.X)
    xs = [cx - 9.5, cx - 5.0, cx, cx + 5.0, cx + 9.5]
    for bx in xs:
        bars = np.maximum(bars, ink.rect(bx - 0.6, top + 5.0, bx + 0.6, base))
    band = ink.rect(cx - 10.5, top + 15.5, cx + 10.5, top + 17.0)
    foot = ink.poly([(cx - 12.5, base), (cx + 12.5, base), (cx + 11.0, base + 6.0), (cx - 11.0, base + 6.0)])
    plinth = ink.rect(cx - 8.0, base + 6.0, cx + 8.0, base + 8.5)
    frame = np.clip(roof + finial + bars + band + foot + plinth, 0, 1)
    ink.paint(ink.outline(frame, 0.7), OUT, 0.85)
    # wnętrze: przydymione, płomień duszy
    ink.paint(ink.rect(cx - 9.5, top + 6, cx + 9.5, base), (14, 18, 16), 0.35)
    s = 0.45 + 0.75 * (1.0 if ready else p)
    fy = base - 4.0
    flame = np.clip(ink.ellipse(cx, fy, 3.6 * s, 3.4 * s) + ink.poly(
        [(cx - 3.2 * s, fy - 0.5), (cx + 0.6 * s, fy - 12.0 * s), (cx + 3.2 * s, fy - 0.5)]), 0, 1)
    br = 1.0 if ready else 0.3 + 0.55 * p
    ink.paint(flame, np.asarray(LIQ_MID) * (1 - br) + np.asarray(SOUL) * br, 0.9)
    ink.paint(ink.ellipse(cx, fy + 0.4, 1.6 * s, 1.8 * s), SOUL_CORE, 0.3 + 0.7 * br)
    ink.emit(ink.soft(cx, fy - 3, 14, 16, 1.4), LIQ_HI, 0.3 + (0.7 if ready else 0.35 * p))
    # żelazo (światło lewa-góra) + zielone odbicie od środka na prętach
    ink.paint(frame, ink.shade(IRON, 0.45, 1.1, cx=cx, cy=26, rx=14, ry=22))
    inner_light = ink.soft(cx, fy - 3, 13, 18, 1.0) * (0.4 + 0.6 * br)
    ink.paint(bars, LIQ_HI, inner_light * 0.75)
    ink.paint(np.clip(frame - ink.shift(frame, -0.8, -0.8), 0, 1), RIM, 0.45)
    # sześć nitów na stopie – zapalają się po kolei
    n_on = 6 if ready else int(round(p * 6))
    for i in range(6):
        nx = cx - 9.0 + i * 3.6
        on = i < n_on
        ink.paint(ink.ellipse(nx, base + 1.6, 0.85, 0.85), LIQ_HI if on else (30, 30, 36), 1.0)
        if on:
            ink.emit(ink.soft(nx, base + 1.6, 2.2, 2.2, 1.2), LIQ_MID, 0.6)
    # tabliczka licznika na stopie
    plate = ink.rect(cx - 7.4, base + 3.0, cx + 7.4, base + 6.4)
    ink.paint(plate, (24, 23, 29))
    ink.paint(ink.outline(plate, 0.4), (90, 88, 100), 0.5)
    out = ink.render()
    return out, {"label": (cx * 4, (base + 4.75) * 4), "foot": (base + 8.5) * 4, "top": 0}


# ------------------------------------------------------------------ A3 całun
def shroud(p, ready):
    ink = W.Ink(120, 208, B=4, seed=13)
    cx = 15.0
    # hak i sznur
    ink.paint(ink.line([(cx, 0), (cx, 5.5)], 0.9), (96, 80, 76))
    ink.paint(ink.ring(cx, 7.2, 1.8, 1.8, 0.7) * (ink.Y > 6.6), IRON)
    top, bot = 9.0, 50.0
    cocoon = ink.poly([(cx - 1.5, top), (cx + 1.5, top), (cx + 4.8, top + 2.5), (cx + 5.6, top + 7.0),
                       (cx + 5.0, top + 10.5), (cx + 8.2, top + 14.0), (cx + 8.8, top + 22.0), (cx + 8.0, top + 30.0),
                       (cx + 6.0, top + 37.0), (cx + 3.2, bot - 0.5), (cx - 2.4, bot - 0.5), (cx - 5.6, top + 37.0),
                       (cx - 7.8, top + 29.0), (cx - 8.6, top + 21.0), (cx - 7.8, top + 14.0), (cx - 4.6, top + 10.5),
                       (cx - 5.4, top + 7.0), (cx - 4.6, top + 2.5)])
    cocoon = np.asarray(cv2.GaussianBlur(cocoon, (0, 0), ink.SS * 0.6) > 0.5, np.float32)
    ink.paint(ink.outline(cocoon, 0.7), OUT, 0.85)
    lin = ink.shade(LINEN, 0.35, 1.05, cx=cx - 1, cy=30, rx=11, ry=22)
    ink.paint(cocoon, lin)
    # pasy płótna (ukośne) i szwy
    wraps = np.zeros_like(ink.X)
    for i in range(9):
        y = 12.5 + i * 4.3
        m = np.abs((ink.Y - y) - (ink.X - cx) * 0.35) < 0.45
        wraps = np.maximum(wraps, m.astype(np.float32))
    wraps *= cocoon
    # nasiąkanie od dołu
    lvl = bot - (1.0 if ready else p) * (bot - top - 2)
    wave = lvl + np.sin(ink.X * 0.9) * 0.6
    soak = cocoon * (ink.Y >= wave)
    ink.paint(soak, ink.vgrad((70, 128, 64), (40, 84, 44), lvl, bot) * (1.25 if ready else 1.0), 0.78)
    ink.paint(cocoon * (np.abs(ink.Y - wave - 0.4) < 0.55), (118, 190, 100), 0.8)
    ink.paint(wraps, (30, 26, 30), 0.75)
    if ready:
        ink.paint(wraps, LIQ_HI, 0.85)
        ink.emit(cocoon * 0.6, LIQ_MID, 0.6)
    else:
        ink.paint(wraps * soak, (110, 190, 96), 0.55)
        ink.emit(soak * 0.5, LIQ_MID, 0.35)
    ink.paint(np.clip(cocoon - ink.shift(cocoon, -0.8, -1.0), 0, 1), RIM, 0.5)
    # sznur oplatający + zawieszka (drewno)
    ink.paint(ink.line([(cx - 5.6, 21.0), (cx + 1.0, 23.2), (cx + 7.0, 22.0)], 0.7), (100, 82, 76))
    ink.paint(ink.line([(cx + 6.5, 22.3), (cx + 8.6, 26.5)], 0.55), (100, 82, 76))
    tag = ink.poly([(cx + 3.6, 26.4), (cx + 14.2, 26.2), (cx + 14.4, 31.4), (cx + 3.8, 31.6)])
    ink.paint(ink.outline(tag, 0.5), OUT, 0.8)
    ink.paint(tag, ink.vgrad((104, 78, 66), (66, 48, 44), 26, 32))
    out = ink.render()
    return out, {"label": ((cx + 9.0) * 4, 28.9 * 4), "foot": 51 * 4}


DESIGNS = {"A1": ("A1 ZALAKOWANY SŁÓJ", jar), "A2": ("A2 RELIKWIARZ-KLATKA", cage), "A3": ("A3 CAŁUN", shroud)}


def label_text(img, kind, meta, ready, timer):
    """Licznik / wynik na etykiecie – font gry (UI)."""
    lx, ly = meta["label"]
    if ready:
        ic = W.soul_icon(1)
        s = "×3"
        w = ic.width + 4 + W.tw(s, 16)
        x0 = round(lx - w / 2)
        img.alpha_composite(ic, (x0, round(ly - ic.height / 2)))
        col = T["void"] if kind == "A1" else T["bone"]
        W.text(img, (x0 + ic.width + 4, round(ly) + 1), s, 16, col, anchor="lm")
    else:
        if kind == "A1":
            W.text(img, (round(lx), round(ly) + 1), timer, 24, T["void"])
        elif kind == "A2":
            W.text(img, (round(lx), round(ly) + 1), timer, 16, T["bone"])
        else:
            W.text(img, (round(lx), round(ly) + 1), timer, 16, T["bone"])


def make(kind, p, ready, timer="2:40"):
    out, meta = DESIGNS[kind][1](p, ready)
    im = out[0].copy()
    label_text(im, kind, meta, ready, timer)
    return (im, out[1]), meta


def place(screen, key, kind, p, ready, timer="2:40"):
    (im, G), meta = make(kind, p, ready, timer)
    x, y, w, h = W.SLOT[key]
    px = x + w / 2 - im.width / 2
    if kind == "A3":
        py = y + 2  # wisi z nadproża przegrody
    elif kind == "A2":
        py = y + h - meta["foot"] - 4
    else:
        py = y + h - meta["foot"] - 5
    return W.put(screen, (im, G), (px, py), clip=W.slot_box(key))


def main(src, out):
    os.makedirs(out, exist_ok=True)
    cells = []
    for kind, (name, _) in DESIGNS.items():
        for lab, p, rd, tm in (("trwa 25%", 0.25, False, "4:10"), ("trwa 60%", 0.6, False, "2:40"),
                               ("gotowe", 1.0, True, "")):
            scr = W.base_screen(src, {"c": "work"})
            scr = place(scr, "c", kind, p, rd, tm)
            cells.append(("%s · %s" % (kind, lab), W.zoom(scr, (586, 690, 876, 990), 2)))
        scr = W.base_screen(src, {"l": "work", "c": "work", "r": "empty"})
        scr = place(scr, "c", kind, 0.6, False)
        scr = place(scr, "l", kind, 1.0, True)
        scr.convert("RGB").save(os.path.join(out, "a_%s_ekran.png" % kind))
    W.sheet(cells, 3, "(A) DESTYLOWANY OCALONY W PRZEGRODZIE · ×2").convert("RGB").save(
        os.path.join(out, "a_arkusz.png"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
