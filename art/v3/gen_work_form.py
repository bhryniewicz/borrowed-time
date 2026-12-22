#!/usr/bin/env python3
"""Druki UNDEVIL INC. (papirus „wersja C” – decyzja autora 21.12.2026) i relikwiarz-klatka Alembiku (makieta „A2”).
ROBOCZE, proceduralnie. Papier i klatka to ILUSTRACJE (filtr liniowy); teksty rysuje gra (UI, tokeny `Pal`).

Wynik:
  assets/ui/form/form_choice_{page,foot}.png  – druk 430 px: wybór losu Ocalonego (WorkForm); `page` = nagłówek +
                                               ROWS linijek 28 px (Pixelify 22/28), gra ucina go na potrzebnej
                                               linijce i dokleja `foot` (szew pod nadrukowaną kreską),
  assets/ui/form/form_list_{page,foot}.png    – druk 344 px bez tytułu i pola pieczątki: szanse Alembiku,
  assets/ui/form/form_photo_{alembic,executioner,confessor,blank}.png – zdjęcia 346×290 przypięte do druku (cały obiekt w kadrze),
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
PHOTO = (346, 290)
BORDER = 7


class Form:
    """Druk C o zadanej szerokości; `stamp` – druk wyboru: tytuł pod paskiem, u dołu prostokątne
    pole na pieczątkę (przerywana ramka tuszem)."""

    HM, TOP, BOT = 28, 12, 10
    ROWS = 20
    SEAM = 6  # kreska stopki leży SEAM px pod ostatnią linijką

    FIELD = (236, 124)  # pole pieczątki (WorkForm: SurvivorForm.FIELD)

    def __init__(self, width, seed, stamp):
        self.W, self.seed, self.stamp = width, seed, stamp
        self.HT, self.HB = (100, 166) if stamp else (62, 40)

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
        if self.stamp:  # podwójna kreska pod tytułem
            d.rectangle([x0, self.HT - 12, x1, self.HT - 11], fill=PRINT + (210,))
            d.rectangle([x0, self.HT - 8, x1, self.HT - 8], fill=PRINT + (150,))
        y0 = H - self.HB
        d.rectangle([x0, y0 + 6, x1, y0 + 7], fill=PRINT + (210,))
        if self.stamp:
            fw, fh = self.FIELD
            self._dashes(d, x1 - fw, y0 + 20, x1, y0 + 20 + fh)
        a = np.asarray(ink.getchannel("A")).astype(float)
        ink.putalpha(Image.fromarray((a * (0.72 + 0.4 * pw.pnoise(H, W, 0.8, s + 7))).clip(0, 255).astype(np.uint8)))
        img.alpha_composite(ink)
        inside = np.asarray(pw.to_rgba(rgb, m).getchannel("A")) > 0
        img.putalpha(Image.fromarray((np.asarray(img.getchannel("A")) * inside).astype(np.uint8)))
        return img

    @staticmethod
    def _dashes(d, x0, y0, x1, y1, dash=12, gap=8):
        """Przerywana ramka 2 px; kreski rozłożone równo, narożniki zawsze pełne."""
        for a, b, horiz in ((x0, x1, True), (y0, y1, False)):
            n = round((b - a + gap) / (dash + gap))
            step = (b - a - dash) / (n - 1)
            for i in range(n):
                p = round(a + i * step)
                for q in ((y0, y1 - 1) if horiz else (x0, x1 - 1)):
                    box = [p, q, p + dash, q + 1] if horiz else [q, p, q + 1, p + dash]
                    d.rectangle(box, fill=PRINT + (215,))

    def save(self, name):
        H = self.HT + self.ROWS * self.HM + self.HB
        full = self.paper(H)
        cut = H - self.HB + self.SEAM
        full.crop((0, 0, self.W, cut)).save(FORM / f"form_{name}_page.png", optimize=True)
        foot = full.crop((0, cut, self.W, H))
        if self.stamp:
            self._match(full, foot)
        foot.save(FORM / f"form_{name}_foot.png", optimize=True)

    USUAL_ROWS = 14  # linijek druku wyboru z opisem na 3 wiersze (SurvivorForm.PHOTO_ROWS + 1 + 3)

    def _match(self, full, foot):
        """Plamy papieru na górze stopki dociągnięte do strony uciętej na USUAL_ROWS – bez widocznego szwu."""
        y = self.HT + self.USUAL_ROWS * self.HM + self.SEAM
        page = np.asarray(full.convert("RGB")).astype(float)
        a = np.asarray(foot).astype(float)
        diff = page[y - 13:y - 4].mean(0) - a[5:14, :, :3].mean(0)
        diff = np.stack([np.convolve(np.pad(diff[:, c], 12, mode="edge"), np.ones(25) / 25, "valid")
                         for c in range(3)], -1)
        fade = np.clip(1 - np.arange(len(a)) / 110.0, 0, 1) ** 1.2
        a[..., :3] = np.clip(a[..., :3] + diff[None] * fade[:, None, None], 0, 255)
        foot.paste(Image.fromarray(a.astype(np.uint8)))


def _backdrop(glow, seed):
    """Zamglona ciemność z plamą światła za postacią."""
    w, h = PHOTO
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    r = np.hypot((xx - w / 2) / (w * 0.48), (yy - h * 0.46) / (h * 0.62))
    k = np.clip(1 - r, 0, 1) ** 1.3 * (0.65 + 0.7 * pw.pnoise(h, w, 16, seed))
    fog = np.clip((yy / h - 0.55) * 1.6, 0, 1) * pw.pnoise(h, w, (7, 26), seed + 1)
    rgb = np.array([20, 18, 24.0]) + k[..., None] * np.array(glow, float) + fog[..., None] * np.array([46, 42, 54.0])
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).convert("RGBA")


def _figure(img, path):
    """Cała postać w odbitce, stopy na cieniu przy dolnej krawędzi."""
    height, dy = img.height - 2 * BORDER - 22, BORDER + 9
    f = Image.open(ROOT / path).convert("RGBA")
    f = f.crop(f.getbbox())
    f = f.resize((round(f.width * height / f.height), height), Image.LANCZOS)
    at = ((img.width - f.width) // 2, dy)
    ground = Image.new("RGBA", img.size, (0, 0, 0, 0))
    fy, cx = dy + height - 5, img.width // 2
    ImageDraw.Draw(ground).ellipse([cx - f.width * 0.62, fy - 9, cx + f.width * 0.62, fy + 9], fill=(4, 3, 6, 210))
    img.alpha_composite(ground.filter(ImageFilter.GaussianBlur(5)))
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


def _box(a, r):
    """Średnia w oknie (2r+1)² – suma skumulowana, brzegi powielone."""
    p = np.pad(a, ((r + 1, r), (r + 1, r)) + ((0, 0),) * (a.ndim - 2), mode="edge").cumsum(0).cumsum(1)
    k = 2 * r + 1
    return (p[k:, k:] - p[:-k, k:] - p[k:, :-k] + p[:-k, :-k]) / (k * k)


def _kuwahara(a, r):
    """Płaskie plamy farby z ostrą krawędzią: w każdym punkcie średnia najspokojniejszej z 4 ćwiartek."""
    h = r // 2
    mean, sq = _box(a, h), _box((a ** 2).sum(-1), h)
    var = sq - (mean ** 2).sum(-1)
    wsum, out = 0.0, 0.0
    for dy in (-h, h):
        for dx in (-h, h):
            m, v = (np.roll(np.roll(q, dy, 0), dx, 1) for q in (mean, var))
            w = 1.0 / (1.0 + np.clip(v, 0, None) / 6.0) ** 4 + 1e-12
            wsum, out = wsum + w, out + m * w[..., None]
    return out / wsum[..., None]


def _strokes(lum, seed, length=15):
    """Faktura pociągnięć pędzla wzdłuż kształtów (szum rozciągnięty stycznie do krawędzi), −1…1."""
    h, w = lum.shape
    gy, gx = np.gradient(_box(lum, 4))
    jxx, jyy, jxy = _box(gx * gx, 9), _box(gy * gy, 9), _box(gx * gy, 9)
    t = 0.5 * np.arctan2(2 * jxy, jxx - jyy) + math.pi / 2
    n = np.random.default_rng(seed).normal(0, 1, (h // 2 + 1, w // 2 + 1)).repeat(2, 0).repeat(2, 1)[:h, :w]
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    acc = np.zeros((h, w))
    for i in range(-length, length + 1):
        ys = np.clip(yy + np.sin(t) * i, 0, h - 1).astype(int)
        xs = np.clip(xx + np.cos(t) * i, 0, w - 1).astype(int)
        acc += n[ys, xs]
    return np.clip(acc / (acc.std() * 2.2), -1, 1)


def alembic_painting():
    """ROBOCZE: cała kolba z odbieralnikiem i paleniskiem z tła Alembiku autora, przemalowana „farbą”:
    plamy (Kuwahara), pociągnięcia pędzla, mocniejsze światło cieczy, bliki na szkle i bąble."""
    k = 3
    x0, y0, x1, y1 = 493, 120, 1085, 616  # px tła 1401×1080, proporcje odbitki
    w, h = PHOTO[0] * k, PHOTO[1] * k
    src = Image.open(ROOM / "alembic-room-bg.png").convert("RGB").crop((x0, y0, x1, y1))
    a = np.asarray(src.filter(ImageFilter.GaussianBlur(1.6)).resize((w, h), Image.BICUBIC)).astype(float)
    for r in (16, 10):
        a = _kuwahara(a, r)
    lum = a.mean(-1)
    st = _strokes(lum, 21)
    a *= 1.0 + 0.11 * st[..., None]
    a = 255 * (np.clip(a * 1.42 / 255, 0, 1) ** 1.08)
    green = np.clip((a[..., 1] - np.maximum(a[..., 0], a[..., 2]) - 70) / 90, 0, 1)[..., None]
    a += green * np.array([30, 8, 14.0]) * (0.85 + 0.35 * st[..., None])
    glow = np.asarray(Image.fromarray((green[..., 0] * 255).astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(16 * k))).astype(float)[..., None] / 255
    a += glow * np.array([14, 62, 22.0])
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGBA")
    s = w / (x1 - x0)

    def pt(x, y):
        return ((x - x0) * s, (y - y0) * s)

    hi = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(hi)

    def arc(cx, cy, rx, ry, a0, a1, width, col):
        """Blik pędzlem: łuk grubszy w środku, cieńszy na końcach."""
        n = 60
        for i in range(n + 1):
            u = i / n
            t = math.radians(a0 + (a1 - a0) * u)
            x, y = pt(cx + rx * math.cos(t), cy + ry * math.sin(t))
            rr = width * k * math.sin(math.pi * min(max(u, 0.04), 0.96)) ** 0.7
            d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col)

    arc(725, 470, 112, 78, 196, 246, 1.5, (206, 246, 190, 190))
    arc(725, 470, 98, 66, 204, 222, 1.0, (232, 255, 220, 210))
    arc(725, 470, 116, 80, 318, 352, 0.9, (150, 226, 130, 150))
    for bx, by, br in ((676, 494, 3.4), (700, 476, 2.4), (742, 488, 4.2), (768, 470, 2.6), (724, 456, 2.0),
                       (790, 492, 3.0), (942, 540, 1.8)):
        (cx, cy), r = pt(bx, by), br * s
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(190, 250, 160, 170), width=k)
        d.ellipse([cx - r * 0.5, cy - r * 0.6, cx, cy - r * 0.1], fill=(236, 255, 224, 210))
    for (xa, ya), (xb, yb) in (((697, 262), (697, 340)), ((928, 474), (928, 528))):
        d.line([pt(xa, ya), pt(xb, yb)], fill=(176, 236, 160, 130), width=2 * k)
    img.alpha_composite(hi.filter(ImageFilter.GaussianBlur(0.8 * k)))
    return img.resize(PHOTO, Image.LANCZOS)


def photos():
    k = _backdrop((120, 26, 30), 3)
    _figure(k, "assets/sprites/v3/helpers/hd/helper-executioner-hd.png")
    photo("executioner", k, 11)
    s = _backdrop((88, 84, 112), 5)
    _figure(s, "assets/sprites/v3/helpers/hd/helper-confessor-hd.png")
    photo("confessor", s, 12)
    photo("alembic", alembic_painting(), 13)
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
    Form(430, 73, True).save("choice")
    Form(344, 91, False).save("list")
    photos()
    cages()
