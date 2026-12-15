"""D269 (Grafik, Q-330 pkt 7): 6 brakujących ikon torów/KEYSTONE drzewka Maszyny w stylu kafli v3 `icon_cog_*`
(128×128, `filter: "linear"`, `display_scale` 0.375): kafel z czarną ramką i wewnętrznym brzegiem, tło z ukośnymi
smugami pędzla, ziarno, winieta; przedmiot żelazny z grubym konturem tuszu, światło z lewej-góry, akcenty kość/czerwień.
Rysowane z nadpróbkowaniem ×4 i zmniejszane (AA). Bez krwi (brak potrzeby wariantu `_reduced`).

  icon_cog_bowl        – Wspólna Misa (pomocnicy): żelazna misa z gulaszem i chochlą z kości, para
  icon_cog_bell        – dzwony / fale: dzwon na wsporniku, serce z kości, linie drgań
  icon_cog_night_shift – KEYSTONE ZMIANA NOCNA: sierp księżyca z kości za zębatką, gwiazdy (tło czerwone)
  icon_cog_jam         – KEYSTONE ZATOR: dwie zębatki zablokowane łomem, iskry (tło czerwone)
  icon_cog_scrap       – Złom: kupka blach, śrub, nakrętki i ułamanej zębatki
  icon_cog_hand        – Ciężka / Lekka Ręka: żelazna rękawica zaciśnięta w pięść, linie uderzenia

Uruchom: python3 art/upgrade_tree/gen_d269_icons.py [--sheet <png>]
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/v3/upgrade_tree"
N = 128
SS = 4
S = N * SS

INK = (10, 9, 12)
IRON_D = (46, 44, 56)
IRON = (74, 71, 88)
IRON_L = (122, 117, 138)
BONE = (239, 212, 212)
BONE_S = (196, 166, 168)
RED = (196, 28, 32)
RED_D = (112, 20, 24)
WOOD = (120, 84, 70)

BGS = {
    "grey": ((82, 77, 90), (110, 104, 118), BONE_S),
    "dark": ((40, 41, 52), (70, 70, 84), (58, 56, 68)),
    "rose": ((110, 82, 86), (150, 118, 120), (150, 118, 120)),
    "red": ((120, 22, 28), (176, 60, 64), (200, 150, 150)),
}


def s(v: float) -> int:
    return int(round(v * SS))


def pts(seq) -> list[tuple[int, int]]:
    return [(s(x), s(y)) for x, y in seq]


def background(kind: str, seed: int) -> Image.Image:
    base, streak, border = BGS[kind]
    rnd = random.Random(seed)
    im = Image.new("RGBA", (S, S), base + (255,))
    st = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(st)
    for _ in range(11):  # ukośne smugi pędzla (z lewej-dołu w prawo-górę, jak w kaflach v3)
        x = rnd.uniform(-40, 150)
        w = rnd.uniform(3, 12)
        a = rnd.randint(110, 230)
        d.line([(s(x - 40), s(140)), (s(x + 60), s(-12))], fill=a, width=s(w))
    st = st.filter(ImageFilter.GaussianBlur(SS * 1.2))
    im = Image.composite(Image.new("RGBA", (S, S), streak + (255,)), im, st)
    # ziarno
    noise = Image.effect_noise((S // 2, S // 2), 40).resize((S, S)).point(lambda v: max(0, v - 128) // 3)
    im = Image.composite(Image.new("RGBA", (S, S), (255, 255, 255, 255)), im, noise)
    # winieta
    vig = Image.new("L", (S, S), 0)
    ImageDraw.Draw(vig).rectangle([s(6), s(6), s(122), s(122)], fill=255)
    vig = ImageChops.invert(vig.filter(ImageFilter.GaussianBlur(s(10)))).point(lambda v: v * 3 // 4)
    im = Image.composite(Image.new("RGBA", (S, S), (0, 0, 0, 255)), im, vig)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, S - 1, S - 1], outline=INK, width=s(2))
    d.rectangle([s(2), s(2), S - 1 - s(2), S - 1 - s(2)], outline=border, width=s(2))
    d.rectangle([s(4), s(4), S - 1 - s(4), S - 1 - s(4)], outline=(0, 0, 0), width=s(0.75))
    return im


class Icon:
    def __init__(self, kind: str, seed: int):
        self.im = background(kind, seed)
        self.shadow = Image.new("L", (S, S), 0)
        self.parts: list[tuple[Image.Image, tuple, float, float]] = []

    def part(self, draw_fn, color, outline: float = 3.0, shade: float = 0.45) -> Image.Image:
        m = Image.new("L", (S, S), 0)
        draw_fn(ImageDraw.Draw(m))
        self.parts.append((m, color, outline, shade))
        return m

    def render(self) -> Image.Image:
        # cień całego przedmiotu: przesunięty w prawo-dół, miękki
        allm = Image.new("L", (S, S), 0)
        for m, _c, o, _sh in self.parts:
            allm = ImageChops.lighter(allm, m.filter(ImageFilter.MaxFilter(_odd(s(o) * 2 + 1))))
        sh = ImageChops.offset(allm, s(5), s(6)).filter(ImageFilter.GaussianBlur(s(3))).point(lambda v: v * 7 // 10)
        self.im = Image.composite(Image.new("RGBA", (S, S), (0, 0, 0, 255)), self.im, sh)
        grad = _light_gradient()
        for m, color, o, shade in self.parts:
            if o > 0:
                om = m.filter(ImageFilter.MaxFilter(_odd(s(o) * 2 + 1)))
                self.im = Image.composite(Image.new("RGBA", (S, S), INK + (255,)), self.im, om)
            fill = Image.new("RGBA", (S, S), color + (255,))
            if shade > 0:  # światło z lewej-góry: rozjaśnienie i przyciemnienie wzdłuż przekątnej
                hi = Image.new("RGBA", (S, S), _mix(color, (255, 240, 240), 0.45) + (255,))
                lo = Image.new("RGBA", (S, S), _mix(color, (0, 0, 0), 0.7) + (255,))
                g = grad.point(lambda v, k=shade: int(v * k))
                fill = Image.composite(hi, fill, g)
                g2 = ImageChops.invert(grad).point(lambda v, k=shade: int(max(0, v - 90) * k * 1.6))
                fill = Image.composite(lo, fill, g2)
            self.im = Image.composite(fill, self.im, m)
        return self.im

    def overlay(self, draw_fn) -> None:
        draw_fn(ImageDraw.Draw(self.im))


def _odd(v: int) -> int:
    return v if v % 2 else v + 1


_GRAD: Image.Image | None = None


def _light_gradient() -> Image.Image:
    global _GRAD
    if _GRAD is None:
        g = Image.linear_gradient("L").resize((S, S))  # góra 0 → dół 255
        g2 = g.rotate(90)
        _GRAD = ImageChops.invert(ImageChops.add(g.point(lambda v: v // 2), g2.point(lambda v: (255 - v) // 2)))
    return _GRAD


def _mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gear_poly(cx, cy, r_out, r_in, teeth, phase=0.0):
    p = []
    for i in range(teeth * 4):
        a = phase + i * math.pi * 2 / (teeth * 4)
        r = r_out if i % 4 in (1, 2) else r_in
        p.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts(p)


def ell(cx, cy, rx, ry):
    return [s(cx - rx), s(cy - ry), s(cx + rx), s(cy + ry)]


def rivet(d, x, y, r=2.2):
    d.ellipse(ell(x, y, r, r), fill=INK)
    d.ellipse(ell(x - 0.5, y - 0.5, r * 0.45, r * 0.45), fill=IRON_L)


# ---------------------------------------------------------------- ikony

def icon_bowl() -> Image.Image:
    ic = Icon("grey", 11)
    # chochla z kości za misą
    ic.part(lambda d: d.line(pts([(86, 22), (66, 66)]), fill=255, width=s(7)), BONE_S, 3, 0.5)
    ic.part(lambda d: d.ellipse(ell(88, 20, 8, 6), fill=255), BONE, 3, 0.4)
    # misa
    ic.part(lambda d: d.chord([s(18), s(36), s(110), s(112)], 0, 180, fill=255), IRON, 3.5, 0.6)
    ic.part(lambda d: d.rectangle([s(48), s(100), s(80), s(108)], fill=255), IRON_D, 3, 0.4)  # stopka
    ic.part(lambda d: d.ellipse(ell(64, 74, 46, 12), fill=255), IRON_L, 3, 0.3)  # brzeg
    ic.part(lambda d: d.ellipse(ell(64, 75, 40, 8.5), fill=255), RED_D, 0, 0)  # zawartość
    ic.part(lambda d: d.ellipse(ell(60, 73, 30, 5), fill=255), RED, 0, 0.2)

    def details(d):
        # kawałki w gulaszu, blik brzegu, nity, para
        for x, y in [(48, 74), (72, 76), (82, 72)]:
            d.ellipse(ell(x, y, 3.2, 2.2), fill=BONE_S)
        d.arc(ell(64, 74, 44, 10.5), 190, 260, fill=BONE, width=s(1.5))
        for x in (30, 64, 98):
            rivet(d, x, 92 if x != 64 else 98)
        for x0 in (40, 58, 76):
            d.line(pts([(x0, 58), (x0 - 4, 50), (x0 + 1, 42), (x0 - 3, 34)]), fill=BONE + (255,), width=s(2), joint="curve")
    ic.render()
    ic.overlay(details)
    return ic.im


def icon_bell() -> Image.Image:
    ic = Icon("dark", 23)
    ic.part(lambda d: d.rectangle([s(30), s(14), s(98), s(22)], fill=255), IRON_D, 3, 0.4)  # belka
    ic.part(lambda d: d.rectangle([s(58), s(20), s(70), s(32)], fill=255), IRON_D, 3, 0.4)  # ucho
    bell = [(64, 26), (80, 30), (86, 44), (88, 64), (96, 84), (104, 90), (104, 96), (24, 96), (24, 90), (32, 84),
            (40, 64), (42, 44), (48, 30)]
    ic.part(lambda d: d.polygon(pts(bell), fill=255), IRON, 3.5, 0.65)
    ic.part(lambda d: d.rectangle([s(22), s(92), s(106), s(100)], fill=255), IRON_L, 3, 0.35)  # wieniec
    ic.part(lambda d: d.ellipse(ell(64, 106, 8, 8), fill=255), BONE, 3, 0.45)  # serce

    def details(d):
        d.line(pts([(48, 40), (44, 62), (36, 84)]), fill=IRON_L + (255,), width=s(2.5))  # blik
        d.line(pts([(30, 80), (98, 80)]), fill=INK, width=s(1.5))
        for x in (40, 64, 88):
            rivet(d, x, 96, 1.8)
        for side in (-1, 1):  # linie drgań
            for k, r in enumerate((52, 60)):
                c = (64 + side * r, 60)
                a0 = -30 if side > 0 else 150
                d.arc(ell(c[0] - side * 30, c[1], 30 + k * 0, 26 + k * 6), a0, a0 + 60, fill=BONE_S, width=s(2))
    ic.render()
    ic.overlay(details)
    return ic.im


def icon_night_shift() -> Image.Image:
    ic = Icon("red", 37)
    # sierp księżyca: koło minus koło
    def moon(d):
        d.ellipse(ell(52, 52, 34, 34), fill=255)
        d.ellipse(ell(70, 40, 30, 30), fill=0)
    ic.part(moon, BONE, 3.5, 0.5)
    ic.part(lambda d: d.polygon(gear_poly(84, 86, 30, 23, 9, 0.2), fill=255), IRON, 3.5, 0.6)
    ic.part(lambda d: d.ellipse(ell(84, 86, 10, 10), fill=255), IRON_D, 3, 0.3)

    def details(d):
        rivet(d, 84, 86, 3.5)
        for a in range(0, 360, 60):
            x = 84 + math.cos(math.radians(a + 15)) * 17
            y = 86 + math.sin(math.radians(a + 15)) * 17
            rivet(d, x, y, 1.8)
        for x, y, r in [(96, 22, 3.5), (108, 44, 2.5), (82, 18, 2)]:  # gwiazdy
            d.polygon(pts([(x, y - r * 2), (x + r * 0.6, y - r * 0.6), (x + r * 2, y), (x + r * 0.6, y + r * 0.6),
                           (x, y + r * 2), (x - r * 0.6, y + r * 0.6), (x - r * 2, y), (x - r * 0.6, y - r * 0.6)]),
                      fill=BONE)
        d.arc(ell(52, 52, 30, 30), 110, 200, fill=(255, 245, 245), width=s(2))
    ic.render()
    ic.overlay(details)
    return ic.im


def icon_jam() -> Image.Image:
    ic = Icon("red", 41)
    ic.part(lambda d: d.polygon(gear_poly(42, 74, 32, 25, 10, 0.0), fill=255), IRON, 3.5, 0.6)
    ic.part(lambda d: d.polygon(gear_poly(92, 54, 26, 20, 8, 0.25), fill=255), IRON_D, 3.5, 0.6)
    ic.part(lambda d: d.ellipse(ell(42, 74, 9, 9), fill=255), IRON_L, 3, 0.4)
    ic.part(lambda d: d.ellipse(ell(92, 54, 7, 7), fill=255), IRON_L, 3, 0.4)
    # łom wbity między zęby
    ic.part(lambda d: d.line(pts([(24, 18), (68, 64)]), fill=255, width=s(7)), IRON_L, 3, 0.5)
    ic.part(lambda d: d.polygon(pts([(64, 58), (76, 66), (70, 74), (62, 66)]), fill=255), IRON_L, 3, 0.4)
    ic.part(lambda d: d.arc(ell(28, 26, 9, 9), 120, 330, fill=255, width=s(7)), IRON_L, 3, 0.5)

    def details(d):
        rivet(d, 42, 74, 3)
        rivet(d, 92, 54, 2.5)
        for a, ln in [(-60, 14), (-20, 18), (20, 12), (-100, 10)]:  # iskry z punktu zatoru
            x0, y0 = 72, 68
            x1 = x0 + math.cos(math.radians(a)) * ln
            y1 = y0 + math.sin(math.radians(a)) * ln
            d.line(pts([(x0 + (x1 - x0) * 0.35, y0 + (y1 - y0) * 0.35), (x1, y1)]), fill=BONE, width=s(2))
        d.line(pts([(30, 22), (62, 56)]), fill=(200, 196, 214), width=s(1.5))
    ic.render()
    ic.overlay(details)
    return ic.im


def icon_scrap() -> Image.Image:
    ic = Icon("grey", 53)
    ic.part(lambda d: d.polygon(pts([(14, 104), (30, 72), (62, 66), (98, 74), (116, 104)]), fill=255), IRON_D, 3, 0.5)
    ic.part(lambda d: d.polygon(pts([(22, 62), (66, 44), (74, 58), (34, 82)]), fill=255), IRON, 3, 0.6)  # blacha
    # ułamana zębatka (wycinek)
    def half_gear(d):
        d.polygon(gear_poly(82, 66, 26, 20, 10, 0.1), fill=255)
        d.polygon(pts([(82, 66), (130, 40), (130, 110), (82, 110)]), fill=0)
    ic.part(half_gear, IRON_L, 3, 0.55)
    ic.part(lambda d: d.regular_polygon((s(52), s(94), s(10)), 6, rotation=10, fill=255), IRON_L, 3, 0.5)  # nakrętka
    ic.part(lambda d: d.line(pts([(84, 20), (100, 48)]), fill=255, width=s(6)), IRON_L, 3, 0.5)  # śruba
    ic.part(lambda d: d.polygon(pts([(76, 20), (88, 12), (94, 22), (82, 30)]), fill=255), IRON, 3, 0.4)

    def details(d):
        d.ellipse(ell(52, 94, 4, 4), fill=INK)
        for x, y in [(36, 66), (58, 54)]:
            rivet(d, x, y, 2)
        for k in range(4):  # gwint
            y = 30 + k * 4.5
            d.line(pts([(87 + k * 2.6 - 3, y + 3), (87 + k * 2.6 + 4, y - 1)]), fill=INK, width=s(1))
        d.ellipse(ell(82, 66, 5, 5), fill=INK)
        d.line(pts([(26, 64), (62, 48)]), fill=(190, 186, 204), width=s(1.5))
        # rdza – czerwonawe plamki
        for x, y in [(40, 92), (96, 92), (70, 96)]:
            d.ellipse(ell(x, y, 3, 2), fill=(132, 66, 58))
    ic.render()
    ic.overlay(details)
    return ic.im


def icon_hand() -> Image.Image:
    ic = Icon("rose", 67)
    ic.part(lambda d: d.rounded_rectangle([s(40), s(82), s(88), s(112)], s(4), fill=255), IRON_D, 3.5, 0.5)  # mankiet
    ic.part(lambda d: d.rounded_rectangle([s(34), s(46), s(94), s(88)], s(10), fill=255), IRON, 3.5, 0.6)  # dłoń
    for i in range(4):  # palce zgięte
        x = 36 + i * 14.5
        ic.part(lambda d, x=x: d.rounded_rectangle([s(x), s(30), s(x + 14), s(56)], s(6), fill=255), IRON_L, 3, 0.5)
    ic.part(lambda d: d.rounded_rectangle([s(22), s(56), s(56), s(72)], s(7), fill=255), IRON_L, 3, 0.5)  # kciuk

    def details(d):
        for i in range(4):
            x = 36 + i * 14.5
            d.line(pts([(x + 3, 44), (x + 11, 44)]), fill=INK, width=s(1.5))
            d.line(pts([(x + 3, 34), (x + 6, 34)]), fill=BONE_S, width=s(1.5))
        for x in (48, 64, 80):
            rivet(d, x, 97, 2)
        d.line(pts([(42, 104), (86, 104)]), fill=INK, width=s(1.5))
        for x0, y0, x1, y1 in [(18, 26, 28, 36), (12, 42, 24, 46), (30, 14, 36, 26)]:  # linie uderzenia
            d.line(pts([(x0, y0), (x1, y1)]), fill=BONE, width=s(2.5))
    ic.render()
    ic.overlay(details)
    return ic.im


ICONS = {
    "icon_cog_bowl": icon_bowl,
    "icon_cog_bell": icon_bell,
    "icon_cog_night_shift": icon_night_shift,
    "icon_cog_jam": icon_jam,
    "icon_cog_scrap": icon_scrap,
    "icon_cog_hand": icon_hand,
}


def main() -> None:
    sheet = None
    if "--sheet" in sys.argv:
        sheet = Path(sys.argv[sys.argv.index("--sheet") + 1])
    out = []
    for id_, fn in ICONS.items():
        im = fn().resize((N, N), Image.LANCZOS)
        im.save(OUT / f"{id_}.png")
        out.append(im)
        print(f"zapisano {OUT / (id_ + '.png')}")
    if sheet:
        refs = [Image.open(OUT / f"icon_cog_{n}.png").convert("RGBA") for n in ("flywheel", "lever", "meathook")]
        w = Image.new("RGBA", (N * 3 * 3, N * 3 * 2 + 8), (30, 30, 36, 255))
        for i, im in enumerate(out + refs[:0]):
            w.paste(im.resize((N * 3 // 1 // 1, N * 3)), ((i % 3) * N * 3, (i // 3) * (N * 3 + 8)))
        w.save(sheet)


if __name__ == "__main__":
    main()
