"""Tła Daru (Portier, Sprzątaczka, Kurier, Dłużnik, Mentor) i Pasera z ilustracji autora – delikatny retusz, 30.12.2026.
Użycie: python3 art/v3/gen_encounter_gifts.py [folder na planszę i wariant B Sprzątaczki]
"""
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from matplotlib.colors import hsv_to_rgb, rgb_to_hsv

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/autor/encounter"
OUT = ROOT / "assets/sprites/v3/encounter"
LUMA = np.array([0.2126, 0.7152, 0.0722])
RNG = np.random.default_rng(92)


def load(name):
    return np.asarray(Image.open(SRC / name).convert("RGB")).astype(float) / 255


def to_img(a):
    # lekki szum przed kwantyzacją – bez pasów w ciemnych przejściach
    return Image.fromarray((a * 255 + RNG.uniform(0, 1, a.shape)).clip(0, 255).astype(np.uint8))


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def soft_mask(size, draw_fn, feather):
    m = Image.new("L", size, 0)
    draw_fn(ImageDraw.Draw(m))
    return np.asarray(m.filter(ImageFilter.GaussianBlur(feather))).astype(float)[..., None] / 255


def blur(a, sigma):
    r = int(3 * sigma + 1)
    g = np.exp(-np.arange(-r, r + 1) ** 2 / (2 * sigma ** 2))
    g /= g.sum()
    for ax in (0, 1):
        pad = [(r, r) if i == ax else (0, 0) for i in range(a.ndim)]
        a = np.apply_along_axis(np.convolve, ax, np.pad(a, pad, mode="edge"), g, "valid")
    return a


def remove_eyes(a):
    """Czerwone oczy pod kapturem -> ciemny kolor otoczenia (średnia ważona pikseli wokół, bez czerwieni)."""
    size = (a.shape[1], a.shape[0])
    area = soft_mask(size, lambda d: d.ellipse((545, 526, 608, 566), fill=255), 3)[..., 0]
    red = smooth(a[..., 0] - a[..., 1], 0.008, 0.02) * area
    hole = np.asarray(to_mask(red > 0.2).filter(ImageFilter.MaxFilter(11))).astype(float) / 255
    box = (slice(480, 620), slice(500, 660))  # wycinek z zapasem, wystarcza dla sigma 5
    keep = (1 - hole)[box][..., None]
    fill = a.copy()
    fill[box] = blur(a[box] * keep, 5) / np.maximum(blur(keep, 5), 1e-4)
    k = np.maximum(blur(hole[box], 1.5), hole[box])[..., None]
    a = a.copy()
    a[box] = a[box] * (1 - k) + fill[box] * k
    return a


def to_mask(b):
    return Image.fromarray((b * 255).astype(np.uint8))


def porter(sigma=1.7):
    a = remove_eyes(load("autor_portier.webp"))
    size = (a.shape[1], a.shape[0])
    # 1. postać: miękka maska wokół sylwetki, bez dzwonka i krawędzi lady
    zoom = [(350, 735), (345, 655), (305, 590), (225, 575), (280, 420), (410, 335), (490, 335), (575, 205),
            (690, 158), (775, 195), (815, 325), (870, 360), (920, 480), (975, 590), (1022, 690), (1015, 735)]
    poly = [(340 + x / 3, 420 + y / 3) for x, y in zoom]
    body = soft_mask(size, lambda d: d.polygon(poly, fill=255), 4)
    a = a * (1 - body) + blur(a, sigma) * body
    # 2. lampka: zieleń -> barwa poświaty za postacią (próbka z najjaśniejszego miejsca)
    patch = a[520:560, 455:490].reshape(-1, 3).mean(0)
    glow = rgb_to_hsv(patch)
    print("poswiata RGB", (patch * 255).round(), "HSV", glow.round(3))
    hsv = rgb_to_hsv(a.clip(0, 1))
    area = soft_mask(size, lambda d: d.ellipse((665, 530, 835, 720), fill=255), 14)
    green = (1 - smooth(hsv[..., 0], glow[0] - 0.012, glow[0])) * smooth(hsv[..., 0], 0.25, 0.33)
    green = blur(green, 1)[..., None]
    new = hsv.copy()
    new[..., 0] = glow[0]
    bright = smooth(hsv[..., 2], 0.25, 0.5)
    new[..., 1] = np.minimum(hsv[..., 1], glow[1]) * (1 - bright) + glow[1] * bright
    rgb = hsv_to_rgb(new)
    rgb *= ((a @ LUMA) / np.maximum(rgb @ LUMA, 1e-4))[..., None]  # ta sama jasność światła
    rgb *= np.minimum(1, 0.96 / rgb.max(-1, keepdims=True))  # bez przepalenia, które psułoby barwę
    k = area * green
    return a * (1 - k) + rgb.clip(0, 1) * k


def cleaner(shift, sat):
    """Turkus poświaty w stronę chłodnego błękitu/fioletu gry; czerwienie i jasność bez zmian."""
    a = load("autor_sprzataczka.webp")
    hsv = rgb_to_hsv(a)
    w = smooth(hsv[..., 0], 0.30, 0.42) * (1 - smooth(hsv[..., 0], 0.60, 0.70))
    new = hsv.copy()
    new[..., 0] += shift * w
    new[..., 1] *= 1 - (1 - sat) * w
    rgb = hsv_to_rgb(new)
    return (rgb * ((a @ LUMA) / np.maximum(rgb @ LUMA, 1e-4))[..., None]).clip(0, 1)


def hood_eyes(name, hood, ovals, box):
    """Tylko oczy -> wnętrze kaptura; poza maską piksele identyczne z oryginałem (stąd zapis bezstratny).
    hood = obrys ciemnego wnętrza bez jaśniejszej lamówki, ovals = oczy, box = wycinek z zapasem na rozmycie."""
    src = np.asarray(Image.open(SRC / name).convert("RGB"))
    a = src.astype(float) / 255
    size = (a.shape[1], a.shape[0])
    inside = Image.new("L", size, 0)
    ImageDraw.Draw(inside).polygon(hood, fill=255)
    inside = np.asarray(inside) > 0
    eyes = Image.new("L", size, 0)
    d = ImageDraw.Draw(eyes)
    for o in ovals:
        d.ellipse(o, fill=255)
    eyes = np.asarray(eyes) > 0
    keep = (inside & ~eyes)[box].astype(float)[..., None]
    fill = blur(a[box] * keep, 5) / np.maximum(blur(keep, 5), 1e-6)
    k = blur((eyes & inside)[box].astype(float), 0.8)[..., None]
    k[k < 0.02] = 0
    out = src.copy()
    out[box] = np.where(k > 0, (a[box] * (1 - k) + fill * k) * 255 + 0.5, src[box]).astype(np.uint8)
    return Image.fromarray(out)


def fence():
    return hood_eyes("autor_paser.webp",
                     [(542, 555), (558, 538), (570, 528), (582, 520), (589, 523), (591, 550),
                      (591, 564), (578, 580), (556, 580), (545, 568)],
                     [(554, 533, 570, 547), (569, 537, 585, 553)], (slice(490, 610), slice(500, 640)))


def courier():
    return hood_eyes("autor_kurier.webp",
                     [(490, 308), (497, 313), (502, 325), (504, 345), (508, 358), (485, 380), (465, 400),
                      (445, 383), (428, 370), (432, 360), (446, 343), (451, 332), (454, 327), (463, 326), (471, 320)],
                     [(451, 324, 469, 338), (478, 326, 494, 340)], (slice(290, 420), slice(410, 530)))


def save(img, path):
    img.save(path, quality=96, method=6)


if __name__ == "__main__":
    p, ca, cb = to_img(porter()), to_img(cleaner(0.018, 0.94)), to_img(cleaner(0.036, 0.88))
    save(p, OUT / "encounter_gift_porter.webp")
    save(ca, OUT / "encounter_gift_cleaner.webp")
    courier().save(OUT / "encounter_gift_courier.webp", lossless=True, method=6)
    shutil.copyfile(SRC / "autor_dluznik.webp", OUT / "encounter_gift_debtor.webp")
    shutil.copyfile(SRC / "autor_mentor.webp", OUT / "encounter_gift_mentor.webp")
    fence().save(OUT / "encounter_fence.webp", lossless=True, method=6)
    if len(sys.argv) > 1:
        dst = Path(sys.argv[1])
        save(cb, dst / "encounter_gift_cleaner_B.webp")
        po = Image.open(SRC / "autor_portier.webp").convert("RGB")
        co = Image.open(SRC / "autor_sprzataczka.webp").convert("RGB")
        box = (400, 450, 850, 700)
        rows = [[("PORTIER ORYGINAL", po), ("PORTIER PO", p)],
                [("ORYGINAL x2", po.crop(box).resize((900, 500), 3)), ("PO x2", p.crop(box).resize((900, 500), 3))],
                [("SPRZATACZKA ORYGINAL", co), ("A (w grze)", ca), ("B", cb)]]
        sheet = Image.new("RGB", (1860, 1600), "#1b1a1d")
        d, y = ImageDraw.Draw(sheet), 10
        for row in rows:
            w = (1840 - 10 * (len(row) - 1)) // len(row)
            for i, (t, im) in enumerate(row):
                h = round(im.height * w / im.width)
                d.text((10 + i * (w + 10), y), t, fill="#f3d8d8", font_size=20)
                sheet.paste(im.resize((w, h), 1), (10 + i * (w + 10), y + 28))
            y += h + 40
        sheet.crop((0, 0, 1860, y)).save(dst / "poprawki.png")
