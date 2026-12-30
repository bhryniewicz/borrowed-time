"""Tła złych eventów (Sabotażysta, Ucieczka z kapsuły, Zepsuty bęben, Zegarmistrz oszust) z ilustracji autora, 30.12.2026.
Użycie: python3 art/v3/gen_encounter_bad.py [folder na planszę i mocniejsze warianty B]
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from matplotlib.colors import hsv_to_rgb, rgb_to_hsv
from gen_encounter_gifts import LUMA, OUT, SRC, blur, load, save, smooth, to_img


def grade(a, hue, sat, gain=1.0, knee=None, top=None, only_below=None):
    """Barwa kolorowych partii przesunięta o `hue`, nasycenie × `sat`, jasność × `gain`; światła powyżej `knee`
    ściśnięte tak, że jasność 0.6 schodzi do `top`. Cienie (niska jasność) prawie bez zmian.
    `only_below` = barwa, od której przesunięcie gaśnie (zieleń dochodzi do turkusu, błękity zostają)."""
    y = a @ LUMA
    w = smooth(y, 0.05, 0.16)
    hsv = rgb_to_hsv(a.clip(0, 1))
    shift = hue if only_below is None else hue * (1 - smooth(hsv[..., 0], only_below - 0.14, only_below))
    hsv[..., 0] = (hsv[..., 0] + shift * w) % 1
    hsv[..., 1] *= 1 - (1 - sat) * w
    rgb = hsv_to_rgb(hsv)
    t = y * (1 + (gain - 1) * w)
    if knee is not None:
        t = np.where(t > knee, knee + (t - knee) * (top - knee) / (0.6 - knee), t)
    rgb *= (t / np.maximum(rgb @ LUMA, 1e-4))[..., None]
    return rgb.clip(0, 1)


def erase(a, box, hole_poly, body_poly, shift, body_blur=0.9):
    """Kształt `hole_poly` -> tło (interpolacja z sąsiednich pikseli tła + faktura z miejsca obok);
    `body_poly` = krawędź sylwetki, która ma zostać. Współrzędne w pikselach obrazu."""
    x0, y0, x1, y1 = box
    size = (a.shape[1], a.shape[0])
    sl = (slice(y0, y1), slice(x0, x1))

    def mask(poly):
        m = Image.new("L", size, 0)
        ImageDraw.Draw(m).polygon(poly, fill=255)
        return m
    hole = np.asarray(mask(hole_poly).filter(ImageFilter.MaxFilter(3)))[sl] > 0
    body = np.asarray(mask(body_poly))[sl] > 0
    src = a[sl]
    known = ~hole & ~np.asarray(mask(body_poly).filter(ImageFilter.MaxFilter(5)))[sl].astype(bool)
    fill = blur(src * known[..., None], 12) / np.maximum(blur(known[..., None].astype(float), 12), 1e-4)
    fill[known] = src[known]
    for _ in range(4000):  # równanie Laplace'a: gładkie przejście między brzegami dziury
        p = np.pad(fill, ((1, 1), (1, 1), (0, 0)), mode="edge")
        n = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4
        fill = np.where(known[..., None], src, n)
    near = a[y0 + shift[1]:y1 + shift[1], x0 + shift[0]:x1 + shift[0]]
    fill = fill + np.clip(near - blur(near, 4), -0.012, 0.012)
    b = blur(body[..., None].astype(float), body_blur)
    h = blur(hole[..., None].astype(float), 1.0)
    dark = np.minimum(src, src[body].mean(0) * 1.15)
    new = fill * (1 - b) + dark * b
    out = a.copy()
    out[sl] = src * (1 - h) + new * h
    return out


def saboteur(strong=False):
    z = lambda pts: [(400 + x / 4, 310 + y / 4) for x, y in pts]
    a = erase(load("autor_sabotazysta.webp"), (460, 325, 600, 440),
              z([(498, 262), (512, 225), (515, 115), (570, 115), (602, 195), (606, 262), (655, 215), (705, 215),
                 (735, 320), (728, 400), (700, 445), (645, 455), (630, 432), (610, 350), (585, 290)]),
              z([(300, 300), (400, 247), (450, 243), (500, 250), (540, 262), (572, 282), (596, 308), (612, 342),
                 (620, 378), (629, 412), (637, 442), (620, 530), (400, 530)]), (55, 0))
    return grade(a, 0.004, 0.86) if strong else grade(a, 0.003, 0.92)


def escape():
    return grade(load("autor_ucieczka.webp"), 0.020, 0.86, 1.0, 0.25, 0.50)


def drum(strong=False):
    a = load("autor_beben.webp")
    return grade(a, -0.060, 0.76, 1.16) if strong else grade(a, -0.035, 0.80, 1.10)


def clockmaker(strong=False):
    z = lambda pts: [(60 + (x - 1125) / 3, 390 + y / 3) for x, y in pts]
    a = erase(load("autor_zegarmistrz.webp"), (110, 400, 290, 500),
              z([(1338, 175), (1400, 140), (1480, 108), (1535, 105), (1548, 78), (1600, 85), (1665, 130), (1715, 180),
                 (1722, 215), (1700, 232), (1640, 240), (1550, 240), (1515, 212), (1440, 235), (1390, 285), (1362, 345), (1340, 320)]),
              z([(1755, 170), (1735, 200), (1722, 240), (1760, 300), (1900, 300), (1900, 100), (1800, 100)]), (0, -45))
    if strong:
        return grade(a, 0.140, 0.74, 1.0, 0.20, 0.38, 0.52)
    return grade(a, 0.110, 0.82, 1.0, 0.22, 0.46, 0.50)


if __name__ == "__main__":
    done = {"saboteur": saboteur(), "escape": escape(), "drum": drum(), "clockmaker": clockmaker()}
    done = {k: to_img(v) for k, v in done.items()}
    for k, im in done.items():
        save(im, OUT / f"encounter_bad_{k}.webp")
    if len(sys.argv) > 1:
        dst = Path(sys.argv[1])
        alt = {k: to_img(f(True)) for k, f in (("saboteur", saboteur), ("drum", drum), ("clockmaker", clockmaker))}
        for k, im in alt.items():
            save(im, dst / f"encounter_bad_{k}_B.webp")
        src = {k: Image.open(SRC / f"autor_{n}.webp").convert("RGB") for k, n in
               (("saboteur", "sabotazysta"), ("escape", "ucieczka"), ("drum", "beben"), ("clockmaker", "zegarmistrz"))}
        rows = []
        for k, t in (("saboteur", "SABOTAZYSTA"), ("escape", "UCIECZKA"), ("drum", "BEBEN"), ("clockmaker", "ZEGARMISTRZ")):
            rows.append([(t + " ORYGINAL", src[k]), ("PO (w grze)", done[k])] + ([("B mocniejszy", alt[k])] if k in alt else []))
            if k in ("saboteur", "clockmaker"):
                x, y = (420, 325) if k == "saboteur" else (75, 390)
                b = (x, y, x + 300, y + 170)
                rows.append([(n + " x3", i.crop(b).resize((900, 510), 3)) for n, i in (("ORYGINAL", src[k]), ("PO", done[k]))])
        rows.append([(n, Image.open(OUT / f"encounter_{n}.webp").convert("RGB")) for n in
                     ("fence", "wager", "gift_debtor", "gift_courier", "gift_porter")])
        sheet = Image.new("RGB", (1860, 4000), "#1b1a1d")
        d, y = ImageDraw.Draw(sheet), 10
        for row in rows:
            n = max(len(row), 3) if "x3" not in row[0][0] else 2
            w = (1840 - 10 * (n - 1)) // n
            for i, (t, im) in enumerate(row):
                h = round(im.height * w / im.width)
                d.text((10 + i * (w + 10), y), t, fill="#f3d8d8", font_size=20)
                sheet.paste(im.resize((w, h), 1), (10 + i * (w + 10), y + 28))
            y += h + 40
        sheet.crop((0, 0, 1860, y)).save(dst / "poprawki.png")
