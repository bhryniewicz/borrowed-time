"""Tło ekranu umów Bractwa Siarki z ilustracji autora (1.01.2027): globalna korekta barw, kształty bez zmian.
Czerń i cień jak w reszcie ilustracji (chłodny fiolet), czerwień przygaszona. Dwa stopnie:
  lekka    – czerwień zostaje, ciemniejsza i spokojniejsza (zapasowa: deal_hell_bg_light)
  siarkowa – czerwień → bordo i fiolet, żar pieców i oczy → bursztyn (w grze od 2.01.2027: deal_hell_bg)
Liczone w OKLCh z krzywych po jasności; zapis bezstratny z drobnym ditherem (bez pasów w mgle).
Użycie: python3 art/v3/gen_sulphur_office.py [--podglad plansza.png (oryginał | lekka | siarkowa)]
"""
import argparse
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from gen_shop_bg_v2 import from_oklab, to_oklab

DIR = Path(__file__).resolve().parents[2] / "assets/sprites/v3/encounter"
SRC = DIR / "sulphur_office_autor.png"
SHADOW = (0.0045, -0.0125)  # a, b cienia w OKLab: średnia 20% najciemniejszych pikseli ilustracji gry
# (L wejścia, L wyjścia, mnożnik nasycenia, odcień w stopniach OKLCh); żar zaczyna się przy L ok. 0.5
CURVES = {
    "lekka": [(0.17, 0.17, 0.85, 8), (0.25, 0.245, 0.85, 10), (0.35, 0.33, 0.80, 11), (0.45, 0.415, 0.78, 16),
              (0.55, 0.515, 0.84, 23), (0.70, 0.66, 0.90, 30)],
    "siarkowa": [(0.17, 0.17, 0.80, -18), (0.25, 0.245, 0.74, -12), (0.35, 0.33, 0.64, -2), (0.43, 0.405, 0.58, 14),
                 (0.48, 0.465, 0.62, 38), (0.54, 0.55, 0.66, 58), (0.62, 0.66, 0.64, 68), (0.70, 0.76, 0.66, 76)],
}
EYES = {"lekka": (1.12, 1.5, 68), "siarkowa": (1.25, 2.1, 74)}  # jasność, nasycenie, odcień żółtych oczu
NAMES = {"lekka": "sulphur_office.webp", "siarkowa": "sulphur_office_amber.webp"}


def smooth(x, lo, hi):
    t = ((x - lo) / (hi - lo)).clip(0, 1)
    return t * t * (3 - 2 * t)


def grade(src, variant):
    lab = to_oklab(src.astype(float) / 255)
    light, a, b = np.moveaxis(lab, -1, 0)
    chroma = np.hypot(a, b)
    guide = gaussian_filter(light, 1.5)  # odcień bez szumu płótna
    x, lum, sat, hue = np.array(CURVES[variant], float).T
    eye = smooth(b / np.maximum(a, 1e-4), 0.42, 0.56) * smooth(chroma, 0.015, 0.03) * smooth(light, 0.27, 0.32)
    eye *= 1 - smooth(chroma, 0.060, 0.080)  # czerwień mgły i pieców o tej jasności jest dużo bardziej nasycona
    gain, eye_sat, eye_hue = EYES[variant]
    h = np.interp(guide, x, hue) * (1 - eye) + eye_hue * eye
    c = chroma * (np.interp(guide, x, sat) * (1 - eye) + eye_sat * eye)
    out_l = np.interp(light, x, lum) * (1 - eye) + light * gain * eye
    out_l = np.where(light < x[0], light, out_l)
    dark = (1 - smooth(light, 0.20, 0.34)) * (1 - eye)  # cień schodzi do wspólnego chłodnego fioletu
    na = c * np.cos(np.radians(h)) * (1 - dark) + (SHADOW[0] + 0.35 * a) * dark
    nb = c * np.sin(np.radians(h)) * (1 - dark) + SHADOW[1] * dark
    noise = np.random.default_rng(166).uniform(-0.5, 0.5, light.shape)[..., None]
    return (from_oklab(np.stack([out_l, na, nb], -1)) * 255 + 0.5 + noise).clip(0, 255).astype(np.uint8)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--podglad")
    args = ap.parse_args()
    before = np.asarray(Image.open(SRC).convert("RGB"))
    parts = [Image.fromarray(before)]
    for name, file in NAMES.items():
        parts.append(Image.fromarray(grade(before, name)))
        parts[-1].save(DIR / file, lossless=True, method=6)
    if args.podglad:
        w, h = 1000, 563
        sheet = Image.new("RGB", (w * 3 + 20, h), "#f3d8d8")
        for i, p in enumerate(parts):
            sheet.paste(p.resize((w, h), 3), (i * (w + 10), 0))
        sheet.save(args.podglad)
