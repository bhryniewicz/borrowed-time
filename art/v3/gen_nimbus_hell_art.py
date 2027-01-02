"""Ilustracje autora z 2.01.2027 do gry: biuro NIMB-u (tło ekranu umów, deal_heaven_bg) i brama piekła (plansza
wejścia na piętro ścieżki Piekła, floor_gate_hell). Globalna korekta barw, kształty bez zmian: mniej nasycenia
(autor: „zbyt nasycone"), cień w chłodny fiolet reszty ilustracji; piekło z czerwieni w wino/bordo, żar bramy zostaje
czerwony. Liczone w OKLCh z krzywych po jasności (jak gen_sulphur_office.py); zapis bezstratny z drobnym ditherem.
Oryginały bajt w bajt obok: *_autor.png. Użycie: python3 art/v3/gen_nimbus_hell_art.py [--podglad plansza.png]
"""
import argparse
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from gen_shop_bg_v2 import from_oklab, to_oklab
from gen_sulphur_office import SHADOW, smooth

ROOT = Path(__file__).resolve().parents[2] / "assets/sprites/v3"
# plik → (oryginał, krzywa [(L, mnożnik L, mnożnik nasycenia, obrót odcienia w stopniach)], cień: (od L, do L, siła,
# ile własnej barwy zostaje w cieniu))
ART = {
    "encounter/nimbus_office.webp": ("encounter/nimbus_office_autor.png",
        [(0.20, 1.0, 0.66, 10), (0.40, 0.985, 0.70, 8), (0.60, 0.98, 0.74, 5), (0.85, 1.0, 0.80, 2)],
        (0.26, 0.46, 0.45, 0.45)),
    "route/floor_gate_hell.webp": ("route/floor_gate_hell_autor.png",
        [(0.17, 1.0, 0.74, -16), (0.28, 0.98, 0.70, -14), (0.40, 0.96, 0.72, -10), (0.52, 0.97, 0.80, -5),
         (0.64, 1.0, 0.88, -1)],
        (0.19, 0.31, 1.0, 0.35)),
}


def grade(src, curve, shadow):
    lab = to_oklab(src.astype(float) / 255)
    light, a, b = np.moveaxis(lab, -1, 0)
    guide = gaussian_filter(light, 1.5)  # odcień bez szumu płótna
    x, lum, sat, turn = np.array(curve, float).T
    t = np.radians(np.interp(guide, x, turn))
    k = np.interp(guide, x, sat)
    na, nb = k * (a * np.cos(t) - b * np.sin(t)), k * (a * np.sin(t) + b * np.cos(t))
    lo, hi, strength, keep = shadow
    dark = (1 - smooth(light, lo, hi)) * strength  # cień schodzi do wspólnego chłodnego fioletu
    na = na * (1 - dark) + (SHADOW[0] + keep * na) * dark
    nb = nb * (1 - dark) + (SHADOW[1] + keep * nb) * dark
    noise = np.random.default_rng(191).uniform(-0.5, 0.5, light.shape)[..., None]
    out = from_oklab(np.stack([light * np.interp(light, x, lum), na, nb], -1))
    return (out * 255 + 0.5 + noise).clip(0, 255).astype(np.uint8)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--podglad")
    ap.add_argument("--bez-zapisu", action="store_true")
    args = ap.parse_args()
    w, h = 960, 540
    sheet = Image.new("RGB", (w * 2 + 10, h * len(ART) + 10 * (len(ART) - 1)), "#f3d8d8")
    for row, (file, (src, curve, shadow)) in enumerate(ART.items()):
        before = np.asarray(Image.open(ROOT / src).convert("RGB"))
        after = Image.fromarray(grade(before, curve, shadow))
        if not args.bez_zapisu:
            after.save(ROOT / file, lossless=True, method=6)
        for i, p in enumerate([Image.fromarray(before), after]):
            sheet.paste(p.resize((w, h), 3), (i * (w + 10), row * (h + 10)))
    if args.podglad:
        sheet.save(args.podglad)
