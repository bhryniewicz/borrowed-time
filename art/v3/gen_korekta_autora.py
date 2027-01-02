"""Ilustracje autora dopasowane do reszty malowanych ilustracji gry (autor 2.01.2027: „te co mocno odbiegają popraw"):
niebo NIMB-u, plansze dwóch upadłych aniołów i portale „Co dalej?". Tylko barwa, kształty bez zmian: krzywa jasności,
nasycenie i odcień po jasności (OKLCh), cień w chłodny fiolet, winieta, lekkie zmiękczenie; w portalach przygaszona
jest sama nasycona mgła. Oryginały bajt w bajt obok: *_autor.png. Zieleń Utylizatora: char_screen_autor3.py.
Użycie: python3 art/v3/gen_korekta_autora.py [id …] [--do katalog]   (--do: zapis próbny zamiast do gry)
"""
import argparse
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from gen_shop_bg_v2 import from_oklab, to_oklab
from gen_sulphur_office import SHADOW, smooth

ROOT = Path(__file__).resolve().parents[2] / "assets/sprites/v3"
# curve: (L wejścia, L wyjścia, mnożnik nasycenia, obrót odcienia w stopniach)
# shadow: (od L, do L, siła, ile własnej barwy zostaje w cieniu) – po jasności oryginału
# tint: barwa (a, b) dodana do szarych miejsc; fire: nasycony żar bierze krzywą jasności tylko w tej części
# vignette: o tyle ciemniejsze rogi; soft: zmiękczenie w px
# vivid: mnożnik (nasycenia, jasności) pełnej barwy i próg nasycenia (od, do) – reszta obrazu bez zmian
ART = {
    "floor_sky_nimbus": dict(file="route/floor_sky_nimbus.png", soft=0.6, vignette=0.14, shadow=(0.34, 0.66, 0.7, 0.40),
        curve=[(0.25, 0.20, 0.55, 12), (0.45, 0.28, 0.58, 12), (0.60, 0.37, 0.62, 9), (0.75, 0.50, 0.76, 5),
               (0.87, 0.69, 0.95, 2), (1.0, 0.92, 1.0, 0)]),
    "boss_splash_angel_nimbus": dict(file="boss_splash/boss_splash_angel_nimbus.png", soft=0.5, vignette=0.12,
        shadow=(0.24, 0.50, 0.7, 0.35), fire=0.5,
        curve=[(0.15, 0.15, 0.75, 8), (0.30, 0.215, 0.75, 8), (0.45, 0.295, 0.75, 7), (0.60, 0.405, 0.85, 4),
               (0.75, 0.58, 1.0, 0), (0.95, 0.84, 1.0, 0)]),
    "boss_splash_angel_sulphur": dict(file="boss_splash/boss_splash_angel_sulphur.png", soft=0.5, vignette=0.08,
        shadow=(0.18, 0.40, 0.75, 0.5), tint=(0.018, -0.010), fire=0.15,
        curve=[(0.12, 0.13, 0.95, -8), (0.25, 0.225, 0.95, -8), (0.40, 0.345, 0.95, -8), (0.55, 0.45, 0.9, -8),
               (0.70, 0.53, 0.9, -4), (0.90, 0.70, 0.9, 0)]),
    "room_choice_bg": dict(file="route/room_choice_portals.png", vivid=(0.68, 0.87, 0.02, 0.09)),
}


def grade(src, soft=0.0, vignette=0.0, shadow=None, curve=None, tint=None, fire=1.0, vivid=None, **_):
    rgb = src.astype(float) / 255
    if soft:
        rgb = gaussian_filter(rgb, (soft, soft, 0))
    light, a, b = np.moveaxis(to_oklab(rgb), -1, 0)
    guide = gaussian_filter(light, 1.5)  # odcień bez szumu płótna
    chroma = gaussian_filter(np.hypot(a, b), 1.5)
    out, na, nb = light, a, b
    if vivid:
        sat, dim, lo, hi = vivid
        m = smooth(chroma, lo, hi)
        k = 1 - m * (1 - sat)
        out, na, nb = light * (1 - m * (1 - dim)), a * k, b * k
    if curve:
        x, lum, sat, turn = np.array(curve, float).T
        hot = smooth(chroma, 0.09, 0.15) * (1 - fire)
        out = np.interp(light, x, lum) * (1 - hot) + light * hot
        t, k = np.radians(np.interp(guide, x, turn) * (1 - hot)), np.interp(guide, x, sat)
        na, nb = k * (a * np.cos(t) - b * np.sin(t)), k * (a * np.sin(t) + b * np.cos(t))
        if tint:
            grey = (1 - smooth(chroma, 0.02, 0.07)) * smooth(guide, 0.22, 0.45)
            na, nb = na * (1 - 0.5 * grey) + tint[0] * grey, nb * (1 - 0.5 * grey) + tint[1] * grey
    if shadow:
        lo, hi, strength, keep = shadow
        dark = (1 - smooth(light, lo, hi)) * strength * (1 - smooth(chroma, 0.07, 0.12))
        na = na * (1 - dark) + (SHADOW[0] + keep * na) * dark
        nb = nb * (1 - dark) + (SHADOW[1] + keep * nb) * dark
    if vignette:
        y, x = np.mgrid[-1:1:light.shape[0] * 1j, -1:1:light.shape[1] * 1j]
        out = out * (1 - vignette * smooth(np.hypot(x, y), 0.55, 1.4))
    noise = np.random.default_rng(194).uniform(-0.5, 0.5, light.shape)[..., None]
    res = from_oklab(np.stack([out, na, nb], -1)) * 255 + 0.5 + noise
    return res.clip(0, 255).astype(np.uint8)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*")
    ap.add_argument("--do", type=Path)
    args = ap.parse_args()
    for name in args.ids or ART:
        file = ROOT / ART[name]["file"]
        src = np.asarray(Image.open(file.with_name(file.stem + "_autor.png")).convert("RGB"))
        Image.fromarray(grade(src, **ART[name])).save((args.do or file.parent) / file.name, optimize=True)
