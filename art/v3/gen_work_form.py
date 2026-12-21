#!/usr/bin/env python3
"""Druki UNDEVIL INC. (papirus „wersja C” – decyzja autora 21.12.2026) i relikwiarz-klatka Alembiku (makieta „A2”).
ROBOCZE, proceduralnie. Papier i klatka to ILUSTRACJE (filtr liniowy); teksty rysuje gra (UI, tokeny `Pal`).

Wynik:
  assets/ui/form/form_choice_{page,foot}.png  – druk 400 px: wybór losu Ocalonego (WorkForm); `page` = nagłówek +
                                               ROWS linijek 28 px (Pixelify 22/28), gra ucina go na potrzebnej
                                               linijce i dokleja `foot` (szew pod nadrukowaną kreską),
  assets/ui/form/form_list_{page,foot}.png    – druk 344 px bez pola opłaty: szanse i kolejka Alembiku,
  assets/ui/form/form_photo_{alembic,executioner,confessor,blank}.png – zdjęcia 306×224 przypięte do druku,
  assets/sprites/v3/alembic_room/alembic-cage.png       – 8 klatek w rzędzie (0–6 nitów zapalonych, 7 = gotowe),
  assets/sprites/v3/alembic_room/alembic-cage-glow.png  – te same klatki, światło (blend ADD).
Papier i rysunek klatki – z makiet art/v3/makiety/papirus_c_formularz.py i alembik_a_naczynie.py.

Uruchom: python3 art/v3/gen_work_form.py
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/v3/makiety"))
import alembik_a_naczynie as naczynie  # noqa: E402
import alembik_wspolne as aw  # noqa: E402
import papirus_c_formularz as pc  # noqa: E402
import papirus_wspolne as pw  # noqa: E402

FORM = ROOT / "assets/ui/form"
ROOM = ROOT / "assets/sprites/v3/alembic_room"
PRINT, RULE, XM = pc.PRINT, pc.RULE, pc.X_MARGIN
PHOTO = (306, 224)
BORDER = 7


class Form:
    """Druk C o zadanej szerokości; `fee` – pole opłaty, linia podpisu i miejsce na pieczątkę u dołu."""

    HT, HM, TOP, BOT = 118, 28, 12, 10
    ROWS = 20
    SEAM = 6  # kreska stopki leży SEAM px pod ostatnią linijką

    def __init__(self, width, seed, fee):
        self.W, self.seed, self.fee = width, seed, fee
        self.HB = 136 if fee else 40

    def paper(self, H):
        W, hp, s = self.W, self.HM, self.seed
        rgb = pw.paper_rgb(H, W, H, s, **pc.PAPER, stain_k=0.5, fib_k=0.55, blot=(44.0, 40.0))
        m = pw.mask_from_edges(H, W, pw.edge_profile(H, H, s + 1, 0.8, 0.4) + 3,
                               pw.edge_profile(H, H, s + 2, 0.8, 0.4) + 3)
        x, yy = np.arange(W), np.arange(H)[:, None] + 0.5
        rng = np.random.default_rng(s + 3)
        tear_t = self.TOP + 1.2 * np.abs(np.sin(x * math.pi / 12)) + rng.random(W) * 1.2
        tear_b = H - self.BOT - 1.2 * np.abs(np.sin(x * math.pi / 12 + 1)) - rng.random(W) * 1.2
        m *= np.clip(yy - tear_t[None, :], 0, 1) * np.clip(tear_b[None, :] - yy, 0, 1)
        for hy in (self.TOP + 1, H - self.BOT - 1):
            for hx in range(6, W, 12):
                m *= np.clip(np.hypot(x[None, :] - hx, yy - hy) - 3.2, 0, 1)
        rgb = pw.edge_darken(rgb, m, (170, 140, 128), 22.0, 0.22)
        rgb = pw.edge_darken(rgb, m, (120, 92, 84), 2.0, 0.4, rim=0.45, rim_col=(110, 84, 78))
        img = pw.to_rgba(rgb, m)
        ink = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(ink)
        x0, x1 = XM + 6, W - 22
        for xm in (XM - 2, XM + 2):
            d.line([(xm, self.TOP + 2), (xm, H - self.BOT - 2)], fill=PRINT + (110,), width=1)
        y = self.HT + hp - 3
        while y < H - self.HB:
            d.line([(x0, y), (x1, y)], fill=RULE + (120,), width=1)
            y += hp
        d.rectangle([x0, 22, x1, 48], fill=PRINT + (235,))
        d.rectangle([x0, 51, x1, 52], fill=PRINT + (200,))
        d.rectangle([x0, self.HT - 12, x1, self.HT - 11], fill=PRINT + (210,))
        d.rectangle([x0, self.HT - 8, x1, self.HT - 8], fill=PRINT + (150,))
        y0 = H - self.HB
        d.rectangle([x0, y0 + 6, x1, y0 + 7], fill=PRINT + (210,))
        if self.fee:
            d.rectangle([x0, y0 + 18, XM + 200, y0 + 58], outline=PRINT + (200,), width=2)
            d.line([(x0, y0 + 94), (XM + 196, y0 + 94)], fill=PRINT + (170,), width=1)
        a = np.asarray(ink.getchannel("A")).astype(float)
        ink.putalpha(Image.fromarray((a * (0.72 + 0.4 * pw.pnoise(H, W, 0.8, s + 7))).clip(0, 255).astype(np.uint8)))
        img.alpha_composite(ink)
        inside = np.asarray(pw.to_rgba(rgb, m).getchannel("A")) > 0
        img.putalpha(Image.fromarray((np.asarray(img.getchannel("A")) * inside).astype(np.uint8)))
        if self.fee:
            pc._scribble(img, XM + 24, y0 + 86)
            pw.seal_slot(img, W - 76, y0 + 74, 42, ink=PRINT, alpha=0.75, label="")
        pc._clip(img, 20, 0)
        return img

    def save(self, name):
        H = self.HT + self.ROWS * self.HM + self.HB
        full = self.paper(H)
        cut = H - self.HB + self.SEAM
        full.crop((0, 0, self.W, cut)).save(FORM / f"form_{name}_page.png", optimize=True)
        full.crop((0, cut, self.W, H)).save(FORM / f"form_{name}_foot.png", optimize=True)


def _backdrop(glow, seed):
    """Zamglona ciemność z plamą światła za postacią."""
    w, h = PHOTO
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    r = np.hypot((xx - w / 2) / (w * 0.48), (yy - h * 0.46) / (h * 0.62))
    k = np.clip(1 - r, 0, 1) ** 1.3 * (0.65 + 0.7 * pw.pnoise(h, w, 16, seed))
    fog = np.clip((yy / h - 0.55) * 1.6, 0, 1) * pw.pnoise(h, w, (7, 26), seed + 1)
    rgb = np.array([20, 18, 24.0]) + k[..., None] * np.array(glow, float) + fog[..., None] * np.array([46, 42, 54.0])
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).convert("RGBA")


def _figure(img, path, height, dy):
    f = Image.open(ROOT / path).convert("RGBA")
    f = f.crop(f.getbbox())
    f = f.resize((round(f.width * height / f.height), height), Image.LANCZOS)
    at = ((img.width - f.width) // 2, dy)
    rim = Image.new("RGBA", f.size, (0, 0, 0, 0))
    rim.putalpha(f.getchannel("A").filter(ImageFilter.MaxFilter(3)).point(lambda v: int(v * 0.8)))
    img.alpha_composite(rim, at)
    img.alpha_composite(f, at)


def photo(name, img, seed):
    """Odbitka: biała ramka, winieta, ziarno, zagięty róg, dwie zszywki."""
    w, h = PHOTO
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    a = np.asarray(img.convert("RGB")).astype(float)
    vig = 1.0 - 0.45 * np.clip(np.hypot((xx / w - 0.5) * 1.5, (yy / h - 0.5) * 1.5) - 0.45, 0, 1)
    a = a * vig[..., None] + np.random.default_rng(seed).normal(0, 2.5, (h, w, 1))
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(out)
    d.rectangle([0, 0, w - 1, h - 1], outline=(222, 208, 200, 255), width=BORDER)
    d.rectangle([0, 0, w - 1, h - 1], outline=(120, 96, 90, 255), width=1)
    d.rectangle([BORDER, BORDER, w - 1 - BORDER, h - 1 - BORDER], outline=(10, 8, 12, 255), width=1)
    for sx in (w * 0.22, w * 0.78):
        d.line([(sx - 9, 4), (sx + 9, 3)], fill=(60, 60, 70, 255), width=3)
        d.line([(sx - 8, 3), (sx + 8, 2)], fill=(200, 200, 212, 255), width=1)
    out.save(FORM / f"form_photo_{name}.png", optimize=True)


def photos():
    k = _backdrop((120, 26, 30), 3)
    _figure(k, "assets/sprites/v3/helpers/hd/helper-executioner-hd.png", 262, 20)
    photo("executioner", k, 11)
    s = _backdrop((88, 84, 112), 5)
    _figure(s, "assets/sprites/v3/helpers/hd/helper-confessor-hd.png", 262, 20)
    photo("confessor", s, 12)
    room = Image.open(ROOM / "alembic-room-bg.png").convert("RGB").crop((526, 196, 1008, 549))
    a = np.asarray(room.resize(PHOTO, Image.LANCZOS)).astype(float) * 1.25
    photo("alembic", Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), 13)
    photo("blank", _backdrop((70, 60, 74), 7), 14)


def cages():
    """Klatka A2: 7 kroków postępu (nity) + gotowa; tabliczka stopy powiększona pod licznik Silkscreen 24."""
    ims, glows = [], []
    for i in range(8):
        ready = i == 7
        im, G = _cage(1.0 if ready else i / 6.0, ready)
        ims.append(im)
        glows.append(G)
    w, h = ims[0].size
    sheet = Image.new("RGBA", (w * 8, h))
    gl = np.zeros((h, w * 8, 3))
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    fall = np.clip((1 - np.hypot((xx - w / 2) / (w * 0.5), (yy - h * 0.6) / (h * 0.62))) / 0.35, 0, 1)[..., None]
    for i, (im, G) in enumerate(zip(ims, glows)):
        sheet.paste(im, (i * w, 0))
        gl[:, i * w:(i + 1) * w] = G * fall
    sheet.save(ROOM / "alembic-cage.png", optimize=True)
    Image.fromarray(np.clip(gl, 0, 255).astype(np.uint8)).save(ROOM / "alembic-cage-glow.png", optimize=True)
    print("klatka", w, h)


def _cage(p, ready):
    """Rysunek z makiety (naczynie.cage), stopa wyższa i szersza (tabliczka 80×26 px), bez łańcucha."""
    n = naczynie
    ink = aw.Ink(200, 208, B=4, seed=12)
    cx, top, base = 25.0, 7.0, 41.0
    roof = ink.poly([(cx, top - 3.5), (cx + 11, top + 4.5), (cx + 11, top + 6), (cx - 11, top + 6), (cx - 11, top + 4.5)])
    finial = ink.ellipse(cx, top - 3.8, 1.4, 1.4) + ink.rect(cx - 0.5, top - 6.5, cx + 0.5, top - 3)
    bars = np.zeros_like(ink.X)
    for bx in (cx - 10, cx - 5, cx, cx + 5, cx + 10):
        bars = np.maximum(bars, ink.rect(bx - 0.6, top + 5, bx + 0.6, base))
    band = ink.rect(cx - 11, top + 16.5, cx + 11, top + 18)
    foot = ink.poly([(cx - 13.5, base), (cx + 13.5, base), (cx + 12, base + 10), (cx - 12, base + 10)])
    frame = np.clip(roof + finial + bars + band + foot, 0, 1)
    ink.paint(ink.outline(frame, 0.7), n.OUT, 0.85)
    ink.paint(ink.rect(cx - 10, top + 6, cx + 10, base), (14, 18, 16), 0.35)
    s, fy = 0.4 + 0.95 * p, base - 4.4
    br = 1.0 if ready else 0.3 + 0.55 * p
    flame = np.clip(ink.ellipse(cx, fy, 3.6 * s, 3.4 * s) + ink.poly(
        [(cx - 3.2 * s, fy - 0.5), (cx + 0.6 * s, fy - 12 * s), (cx + 3.2 * s, fy - 0.5)]), 0, 1)
    ink.paint(flame, np.asarray(n.LIQ_MID) * (1 - br) + np.asarray(n.SOUL) * br, 0.9)
    ink.paint(ink.ellipse(cx, fy + 0.4, 1.6 * s, 1.8 * s), n.SOUL_CORE, 0.3 + 0.7 * br)
    ink.emit(ink.soft(cx, fy - 3, 15, 18, 1.4), n.LIQ_HI, 0.3 + (0.7 if ready else 0.35 * p))
    ink.paint(frame, ink.shade(n.IRON, 0.45, 1.1, cx=cx, cy=26, rx=15, ry=23))
    ink.paint(bars, n.LIQ_HI, ink.soft(cx, fy - 3, 13, 18, 1.0) * (0.4 + 0.6 * br) * 0.75)
    ink.paint(np.clip(frame - ink.shift(frame, -0.8, -0.8), 0, 1), n.RIM, 0.45)
    for i in range(6):
        nx, on = cx - 10 + i * 4, i < (6 if ready else round(p * 6))
        ink.paint(ink.ellipse(nx, base + 1.5, 0.9, 0.9), n.LIQ_HI if on else (30, 30, 36), 1.0)
        if on:
            ink.emit(ink.soft(nx, base + 1.5, 2.2, 2.2, 1.2), n.LIQ_MID, 0.6)
    plate = ink.rect(cx - 10.5, base + 3, cx + 10.5, base + 9.5)
    ink.paint(plate, (20, 19, 25))
    ink.paint(ink.outline(plate, 0.4), (90, 88, 100), 0.5)
    return ink.render()


if __name__ == "__main__":
    FORM.mkdir(parents=True, exist_ok=True)
    Form(400, 73, True).save("choice")
    Form(344, 91, False).save("list")
    photos()
    cages()
