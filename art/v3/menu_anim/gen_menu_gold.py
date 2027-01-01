# Złote świece w tle menu (autor, 1.01.2027: „zamiast czerwonych żółta, złota poświata”).
#   python3 art/v3/menu_anim/gen_menu_gold.py
# Czyta ilustrację autora (menu-office.png, NIE zmienia jej) i zapisuje kopię menu-office-gold.png, której używa gra
# (wpis `menu_office` w data/assets.json). Zmienia się tylko nadmiar czerwieni wokół świec: płomień, wosk, poświata
# i odbicia. Chorągwie zostają czerwone.
import cv2
import numpy as np
from gen_menu_masks import CANDLES, DIR, H, W, X, Y, blur, smooth

GOLD = np.array([1.0, 0.66, 0.24], np.float32)  # odcień światła (R, G, B) – Pal.GOLD rozgrzane do świecy
SOFT = 4.0  # px: rozmycie świecy i płomienia
HALO = 0.12  # dołożona poświata, żeby świece naprawdę świeciły na złoto


def main():
    src = cv2.imread(DIR + "menu-office.png").astype(np.float32) / 255
    b, g, r = cv2.split(src)

    # gdzie wolno zmieniać: nad blatami i wokół świec, bez chorągwi
    area = smooth(705, 725, Y)
    for x, top, base, reach, k in CANDLES:
        d = np.hypot((X - x) / (reach * 1.5), np.minimum(Y - top, 0) / (reach * 1.15))
        area = np.maximum(area, 1 - smooth(0.8, 1.15, d))
    flag = smooth(1052, 1062, X) * (1 - smooth(1128, 1138, X)) * (1 - smooth(700, 716, Y))
    area *= 1 - flag

    extra = np.clip(r - np.maximum(g * 1.02, b * 0.9), 0, 1) * area  # ile tu czerwonego światła
    hue = blur(np.clip(extra / 0.03, 0, 1), 7)  # miękko, bez kostek po kompresji oryginału
    dark = np.minimum(g, b)
    glow = np.clip(r - dark, 0, 1) * hue
    out = [r * (1 - hue) + (dark + glow * 1.06) * hue,
           g * (1 - hue) + (dark + glow * GOLD[1]) * hue,
           b * (1 - hue) + (dark + glow * GOLD[2]) * hue]
    hot = smooth(0.5, 0.95, glow)  # środek płomienia jaśniejszy, prawie kremowy
    halo = np.zeros_like(X)
    for x, top, base, reach, k in CANDLES:
        d2 = (X - x) ** 2 + ((Y - top - 6) * 1.1) ** 2
        halo = np.maximum(halo, k * (0.65 * np.exp(-d2 / (2 * (reach * 0.5) ** 2)) + 0.9 * np.exp(-d2 / (2 * 20.0 ** 2))))
    halo *= HALO * (1 - 0.9 * blur(flag, 3))
    art = []
    for c, v in enumerate(out):
        v = v + hot * (0.08, 0.16, 0.2)[c]
        art.append(v + (1 - np.clip(v, 0, 1)) * halo * GOLD[c])
    noise = np.random.default_rng(1).random((H, W), np.float32) - 0.5  # poświata bez pasków
    im = np.stack(art[::-1], -1) * 255 + (noise * np.clip(halo * 40, 0, 1))[..., None]
    # świece tak samo zamglone jak reszta obrazu (autor: „muszą być bardziej rozmazane”)
    haze = blur(im, SOFT)
    for x, top, base, reach, k in CANDLES:
        near = np.exp(-((X - x) / 30) ** 4 - ((Y - (top + base) / 2 + 4) / 34) ** 4)[..., None]
        im = im * (1 - near) + haze * near
    cv2.imwrite(DIR + "menu-office-gold.png", np.uint8(np.clip(np.round(im), 0, 255)))


if __name__ == "__main__":
    main()
