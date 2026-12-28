#!/usr/bin/env python3
"""Ilustracja Zegarmistrza na niebiesko (autor 28.12.2026): zielone i czerwone światła → `volt` / `volt-dark` gry.

    python3 art/v3/char_screen_clockmaker_blue.py [plik_wyjściowy.png]   (albo --lampka: panel_lamp_blue_on)

Wejście: art/v3/src/char_screen_clockmaker_orig.png (oryginał, poza manifestem i grą). Praca w Lab. Najpierw odejmowana
jest fioletowa mgła samej ilustracji (barwa zależna od jasności); to, co zostaje w stronę zieleni albo czerwieni, jest
miarą „ile tu światła” – bez progu, więc miękkie przejścia i pociągnięcia pędzla zostają. Kaptur, płaszcz, ręka, tarcza
i mgła mają tę miarę ≈ 0 i zostają nietknięte. Dawna zieleń = głęboka poświata (volt-dark), dawna czerwień = płomienie
z gorącym rdzeniem (volt); od płomieni domalowana jest słaba poświata, łamana fakturą pędzla."""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/src/char_screen_clockmaker_orig.png"
OUT = ROOT / "assets/sprites/characters/screen/char_screen_clockmaker.png"
# barwa fioletowej mgły: L → a, b (mediany oryginału poza światłami)
BASE_L, BASE_A, BASE_B = [0, 7, 13, 19, 25, 31, 50], [3.0, 4.8, 5.9, 6.7, 7.6, 9.0, 9.5], [-3.5, -5.9, -6.9, -8.2, -9.7, -11.0, -12.0]
GREEN, RED = np.array([-0.73, 0.68]), np.array([0.76, 0.65])  # kierunki świateł od mgły w Lab
NOISE = 1.6                 # odchył barwy poniżej tego = szum mgły
FULL_G, FULL_R = 27.0, 34.0  # odchył, przy którym światło jest w pełni niebieskie
LIFT_R = 13.0               # rdzeń płomienia jaśnieje (czerwień jest z natury ciemniejsza niż volt)
SPILL = 7.0                 # domalowana poświata płomieni (jednostki L)


def token(name):
    for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]:
        if t["name"] == name:
            h = t["value"]
            rgb = np.array([[[int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]]], np.float32)
            return cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB)[0, 0]
    raise KeyError(name)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lamp():
    """Lampka licznika mocy na automacie (`panel_lamp_blue_on`) z zielonej: ta sama kopułka, odcień `volt`."""
    d = ROOT / "assets/ui/side_panel/hood"
    im = np.asarray(Image.open(d / "lamp_green_on.png").convert("RGBA"), np.float32) / 255
    lab = cv2.cvtColor(im[..., :3].copy(), cv2.COLOR_RGB2LAB)
    v = token("volt")
    ch = np.minimum(np.hypot(lab[..., 1], lab[..., 2]), 44) * ss(2, 10, -lab[..., 1])
    lab[..., 1:] = lab[..., 1:] * (1 - ss(2, 10, -lab[..., 1]))[..., None] + ch[..., None] * v[1:] / np.hypot(*v[1:])
    rgb = np.clip(cv2.cvtColor(lab, cv2.COLOR_LAB2RGB), 0, 1)
    Image.fromarray(np.uint8(np.dstack([rgb, im[..., 3]]) * 255 + 0.5)).save(d / "lamp_blue_on.png", optimize=True)


def main():
    if "--lampka" in sys.argv:
        return lamp()
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    lab = cv2.cvtColor(np.asarray(Image.open(SRC).convert("RGB"), np.float32) / 255, cv2.COLOR_RGB2LAB)
    L, ab = lab[..., 0], lab[..., 1:]
    base = lambda l: np.dstack([np.interp(l, BASE_L, BASE_A), np.interp(l, BASE_L, BASE_B)]).astype(np.float32)
    off = ab - base(L)
    g = np.clip((off @ GREEN - NOISE) / FULL_G, 0, None)
    r = np.clip((off @ RED - NOISE) / FULL_R, 0, None)
    tg, tr = 1 - np.exp(-1.9 * g), 1 - np.exp(-1.9 * r)            # nasycenie dobija miękko, bez płaskiej plamy
    t = np.clip(np.maximum(tg, tr), 0, 1)

    # jasność: zieleń bez zmian, płomienie jaśniejsze w rdzeniu
    core = ss(0.45, 1.6, r) * ss(16, 40, L)
    L2 = L + LIFT_R * core
    # poświata płomieni na mgle i murze: dwie szerokości, łamane dawną fakturą (jasne pociągnięcia łapią więcej)
    fire = ss(0.35, 1.1, r) * L / 40
    halo = 0.6 * cv2.GaussianBlur(fire, (0, 0), 26) + 0.9 * cv2.GaussianBlur(fire, (0, 0), 70)
    grain = np.clip(1 + (L - cv2.GaussianBlur(L, (0, 0), 14)) * 0.16, 0.45, 1.7)
    halo = np.clip(halo * grain * ss(3, 17, L), 0, 0.8) * (1 - t)
    L2 = L2 + SPILL * halo

    # niebieski zależny od jasności: granat → volt-dark → volt → chłodny blask
    vd, v = token("volt-dark"), token("volt")
    ls = [0, 12, 24, vd[0], 48, v[0], 85]
    blue = np.dstack([np.interp(L2, ls, [4, 7, 8.5, vd[1], 2.0, v[1], -4]),
                      np.interp(L2, ls, [-8, -21, -32, vd[2] - 1, -41.5, v[2], -24])]).astype(np.float32)
    # pędzel nie ma jednej farby: drobne odchyły od niebieskiego idą za fakturą dawnej barwy
    vary = off - cv2.GaussianBlur(off, (0, 0), 9)
    blue += np.clip(vary * 0.30, -4, 4) * t[..., None]
    k = np.clip(t * np.where(tr > tg, 1.0, 0.88) + 0.75 * halo, 0, 1)[..., None]
    clean = ab - (g * FULL_G)[..., None] * GREEN - (r * FULL_R)[..., None] * RED   # bez zieleni i czerwieni; mgła bez zmian
    ab2 = clean * (1 - k) + blue * k
    rgb = cv2.cvtColor(np.dstack([L2, ab2]).astype(np.float32), cv2.COLOR_LAB2RGB)
    dith = np.random.default_rng(1).uniform(-0.5, 0.5, rgb.shape) * (k > 0.02)   # bez pasów na gładkiej poświacie
    Image.fromarray(np.uint8(np.clip(rgb * 255 + dith + 0.5, 0, 255))).save(out, optimize=True)


if __name__ == "__main__":
    main()
