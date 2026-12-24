#!/usr/bin/env python3
"""Plansze do makiety `gen_stamp_signs.py`: `plansza_ABC.png` i `na_drukach.png` (na istniejących zrzutach gry).
Użycie: python3 art/v3/gen_stamp_signs_board.py <katalog wyjściowy> <raport.png> <perk.png> <termin.png>"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFont

import gen_stamp_signs as sg
import gen_work_form as wf

OUT = Path(sys.argv[1])
FNT = str(sg.g.ROOT / "assets/fonts/SpecialElite-Regular.ttf")
SANS = str(sg.g.ROOT / "assets/fonts/BTSilkscreenPL.ttf")
DARK, RED = (38, 30, 36), (139, 48, 54)
DIRS = (("A", "RAMKA + PIKTOGRAM"), ("B", "OKRĄGŁY, PIERŚCIEŃ Z NAZWĄ"), ("C", "ZNAK FIRMY + KRATKA"))


def font(px, f=FNT):
    return ImageFont.truetype(f, px)


def imprint(kind, sign, box, deg=-4.0, pad=7):
    """Odcisk przeskalowany jak `LevelPaper.stamp`: wpisany w pole minus margines, potem obrót."""
    im = Image.open(OUT / f"odciski/{kind}_{sign}.png")
    k = min((box[2] - box[0] - 2 * pad) / im.width, (box[3] - box[1] - 2 * pad) / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    im = im.rotate(-deg, Image.BICUBIC, expand=True)
    return im, (round((box[0] + box[2] - im.width) / 2), round((box[1] + box[3] - im.height) / 2))


def put(page, kind, sign, box, **kw):
    im, at = imprint(kind, sign, box, **kw)
    page.paste(im, at, im)


def dashed(d, box, col=RED):
    x0, y0, x1, y1 = box
    for x in range(x0, x1, 16):
        d.line([(x, y0), (min(x + 10, x1), y0)], fill=col, width=2)
        d.line([(x, y1), (min(x + 10, x1), y1)], fill=col, width=2)
    for y in range(y0, y1, 16):
        d.line([(x0, y), (x0, min(y + 10, y1))], fill=col, width=2)
        d.line([(x1, y), (x1, min(y + 10, y1))], fill=col, width=2)


def board():
    lab, col, row, top = 330, 730, 262, 170
    W, H = lab + 3 * col + 20, top + row * len(sg.SIGNS) + 24
    page = Image.fromarray(np.clip(wf.pw.paper_rgb(H // 2, W // 2, max(H, W) // 2, 77, **wf.pc.PAPER, stain_k=0.4, fib_k=0.5), 0, 255).astype(np.uint8)).resize((W, H), Image.LANCZOS)
    d = ImageDraw.Draw(page)
    d.text((24, 26), "STEMPLE BEZ SŁÓW", font=font(27), fill=DARK)
    for i, (k, name) in enumerate(DIRS):
        x = lab + i * col
        d.text((x + 14, 20), f"{k}  {name}", font=font(34), fill=RED)
        for dx, t in ((14, "×3 (wobec 130×80)"), (424, "130×80"), (424 + 24, "")):
            d.text((x + dx, 74), t, font=font(20), fill=DARK)
        d.text((x + 424, 104), "i pole druku 260×124", font=font(20), fill=DARK)
        d.line([(x, 14), (x, H - 20)], fill=RED, width=2)
    for r, (sid, name, words, _, _) in enumerate(sg.SIGNS):
        y = top + r * row
        d.line([(16, y - 14), (W - 16, y - 14)], fill=RED, width=2)
        head = name.split(". ", 1)
        d.text((24, y + 60), head[0] + ".", font=font(28), fill=DARK)
        yy = y + 60
        line = ""
        for w in head[1].split():
            if line and d.textlength(line + " " + w, font=font(28)) > 240:
                d.text((70, yy), line, font=font(28), fill=DARK)
                yy, line = yy + 34, w
            else:
                line = (line + " " + w).strip()
        d.text((70, yy), line, font=font(28), fill=DARK)
        yy += 44
        for part in words.replace(" · ", " / ").split(" / "):
            d.text((70, yy), part, font=font(19), fill=RED)
            yy += 25
        for i, (k, _) in enumerate(DIRS):
            x = lab + i * col
            put(page, k, sid, (x + 10, y, x + 400, y + 236), pad=8)
            a, b = (x + 424, y + 4, x + 554, y + 84), (x + 424, y + 104, x + 684, y + 228)
            dashed(d, a)
            dashed(d, b)
            put(page, k, sid, a, pad=5)
            put(page, k, sid, b)
    page.save(OUT / "plansza_ABC.png", optimize=True)


def prints(report, perk, term):
    """Kierunki (wiersze) × prawdziwe druki (kolumny), wycinki 1:1, na końcu duży stempel kontroli na cały ekran."""
    perk = perk.copy()  # pole środkowego druku ma „ducha” pieczątki – czysty papier z lewego druku
    src = np.asarray(perk.crop((122, 784, 370, 894)), np.float32)
    lit = np.asarray(perk.crop((540, 905, 860, 920)), np.float32).mean((0, 1)) / np.asarray(perk.crop((82, 905, 402, 920)), np.float32).mean((0, 1))
    perk.paste(Image.fromarray(np.clip(src * lit, 0, 255).astype(np.uint8)), (580, 784))
    shots = (("RAPORT PRZEGRANEJ: odrzucone", report, (1086, 40, 1910, 920), REPORT, "denied", -4),
             ("DRUK PERKA: zatwierdzone", perk, (476, 150, 926, 940), PERK, "approved", -5),
             ("PRZEDŁUŻENIE TERMINU: umorzono", term, (1010, 20, 1900, 920), TERM, "waived", -4))
    ch, gap, lab = 470, 24, 60
    widths = [c[2][2] - c[2][0] for c in shots] + [835]
    W, H = lab + sum(widths) + gap * 4, 70 + 3 * (ch + gap)
    page = Image.new("RGB", (W, H), (27, 26, 29))
    d = ImageDraw.Draw(page)
    dark = {k: sg.render(k, "control", 620, sg.g.INK_DARK) for k in "ABC"}
    for r, k in enumerate("ABC"):
        y, x = 70 + r * (ch + gap), lab
        d.text((14, y + ch // 2 - 24), k, font=font(48), fill=(233, 220, 212))
        for (name, shot, crop, field, sid, deg), w in zip(shots, widths):
            s = shot.copy()
            put(s, k, sid, field, deg=deg, pad=9)
            page.paste(s.crop((crop[0], crop[3] - ch, crop[2], crop[3])), (x, y))
            if r == 0:
                d.text((x, 24), name, font=font(24), fill=(233, 220, 212))
            x += w + gap
        full = ImageEnhance.Brightness(perk).enhance(0.35)
        im = dark[k].rotate(4, Image.BICUBIC, expand=True)
        full.paste(im, ((1920 - im.width) // 2, (1080 - im.height) // 2), im)
        page.paste(full.resize((835, 470), Image.LANCZOS), (x, y))
        if r == 0:
            d.text((x, 24), "ŚRODEK EKRANU: kontrola (ekran zmniejszony)", font=font(24), fill=(233, 220, 212))
    page.save(OUT / "na_drukach.png", optimize=True)


REPORT = (1557, 720, 1857, 866)
PERK = (574, 776, 836, 901)
TERM = (1562, 699, 1863, 858)

if __name__ == "__main__":
    board()
    prints(*[Image.open(p).convert("RGB") for p in sys.argv[2:5]])
    print("ok")
