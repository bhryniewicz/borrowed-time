#!/usr/bin/env python3
"""Sztandar nazwy ekranu (lewy górny róg ekranu; v2 – uwagi autora 20.12.2026).

Autor: „sztandar ma wyglądać jak sztandary na prawym panelu – ten sam bordowy kolor; dosłownie taki sztandar obrócony
o 90°, wychodzący od lewej krawędzi ekranu, bez metalowego drążka/obręczy”. Dlatego materiał NIE jest rysowany od
nowa: bierzemy piksele lewego dolnego sztandaru z ramy panelu (assets/ui/side_panel/v6/side-panel-top.png – te same
piksele, które gen_side_panel_v6.py zostawia z obrazu źródłowego, FLAG_KEEP_SRC), wycinamy go z kamienia (maska
czerwieni jak w gen_side_panel_v6.keep_flags), zdejmujemy krzyż (łata z niższych wierszy tej samej tkaniny) i obracamy
o 90° (góra sztandaru → lewa krawędź ekranu, postrzępiony koniec → w prawo).

Części (ScreenBanner składa je w grze; ilustracja z ramy panelu – filtr liniowy, skala z ScreenBanner.SCALE):
* flag-mid.png  – długi pas tkaniny pod napis (ping-pong odcinka bez krzyża, ok. 460 px) – gra przycina do długości
  napisu, zaczyna od lewej krawędzi ekranu;
* flag-tail.png – postrzępiony, zwężający się koniec sztandaru (wiewa: gra przesuwa paski kolumn w pionie).
Wyjście: assets/ui/banner/flag-*.png + podgląd art/previews/screen_banner.png.
Użycie: python3 art/v3/gen_screen_banner.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/ui/side_panel/v6/side-panel-top.png"
OUT = ROOT / "art/v3/src/banner"  # od 24.12.2026 sztandary w grze maluje three/banner – to wzór barwy
PREVIEW = ROOT / "art/previews/screen_banner.png"

FLAG_BOX = (36, 630, 102, 852)  # lewy dolny sztandar panelu (px ramy 519×1080), jak FLAG_BOXES[2] w gen_side_panel_v6
WARM_THR, WARM_SAT = 14, 0.25  # próg czerwieni (FRAME_WARM_THR / FRAME_WARM_SAT z gen_side_panel_v6)
BODY = (702, 794)  # wiersze tkaniny pod napis (z krzyżem – zdjętym)
CROSS = (50, 702, 90, 750)  # krzyż [x0, y0, x1, y1) – łatany wierszami niżej o CROSS_SHIFT
CROSS_SHIFT = 46
TAIL = (790, 852)  # postrzępiony koniec
MID_LEN = 460
BODY_STRETCH = 2.2


def flag_rgba() -> np.ndarray:
    a = np.asarray(Image.open(SRC).convert("RGBA")).astype(np.float32)
    x0, y0, x1, y1 = FLAG_BOX
    f = a[y0:y1, x0:x1].copy()
    rg = f[..., 0] - f[..., 1]
    red = (rg > WARM_THR) & (rg > WARM_SAT * np.maximum(f[..., 0], 1))
    m = ndimage.binary_fill_holes(ndimage.binary_closing(red, iterations=2))
    # zdjęcie krzyża: jaśniejsze piksele w pudełku krzyża (+1 px) zastąpione tkaniną z wierszy niżej
    cx0, cy0, cx1, cy1 = CROSS
    lum = f[..., :3].mean(axis=2)
    box = np.zeros(m.shape, bool)
    box[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0] = True
    cross = box  # całe pudełko krzyża (z cieniem) – łata z tej samej tkaniny niżej
    src_rows = np.roll(f, -CROSS_SHIFT, axis=0)
    soft = ndimage.gaussian_filter(cross.astype(np.float32), 1.0)[..., None]
    soft = np.clip(soft * 1.2, 0, 1)
    f[..., :3] = f[..., :3] * (1 - soft) + src_rows[..., :3] * soft
    f[..., 3] = np.where(m, 255, 0)
    return f


def rot(a: np.ndarray) -> np.ndarray:
    """Obrót o 90° w lewo: góra sztandaru → lewa krawędź, lewa krawędź tkaniny → dół."""
    return np.ascontiguousarray(np.rot90(a, k=1))


def main() -> None:
    f = flag_rgba()
    y0 = FLAG_BOX[1]
    body = f[BODY[0] - y0:BODY[1] - y0]
    tail = f[TAIL[0] - y0:TAIL[1] - y0]
    # przycięcie kolumn do tkaniny (wspólne dla części – ta sama wysokość po obrocie)
    cols = np.nonzero((f[..., 3] > 0).any(axis=0))[0]
    c0, c1 = cols.min(), cols.max() + 1
    body, tail = body[:, c0:c1], tail[:, c0:c1]
    # pas pod napis: odcinek rozciągnięty wzdłuż długości ×BODY_STRETCH (smugi fałd biegną wzdłuż sztandaru, więc
    # rozciągnięcie wygląda naturalnie i odsuwa szwy), potem ping-pong (bez szwów) do MID_LEN wierszy
    import cv2
    body = cv2.resize(body, (body.shape[1], int(body.shape[0] * BODY_STRETCH)), interpolation=cv2.INTER_CUBIC)
    body[..., 3] = np.where(body[..., 3] > 127, 255, 0)
    body = np.clip(body, 0, 255)
    seg = [body, body[::-1]]
    strip = []
    n = 0
    i = 0
    while n < MID_LEN:
        s = seg[i % 2]
        strip.append(s)
        n += s.shape[0]
        i += 1
    mid = np.concatenate(strip, axis=0)[:MID_LEN]
    # brzegi tkaniny bez półprzezroczystych dziur (pełna alfa w kolumnach tkaniny)
    mid_r = rot(mid).astype(np.uint8)
    tail_r = rot(tail).astype(np.uint8)
    # obrót odwraca kolejność: rot90 w lewo przenosi wiersz 0 (góra) na lewą kolumnę – dla pasa długość = szerokość
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(mid_r, "RGBA").save(OUT / "flag-mid.png")
    Image.fromarray(tail_r, "RGBA").save(OUT / "flag-tail.png")
    # podgląd: pas 220 px + koniec, ×3
    W = 220 + tail_r.shape[1]
    H = mid_r.shape[0]
    pv = Image.new("RGBA", (W + 8, H + 8), (36, 35, 42, 255))
    pv.alpha_composite(Image.fromarray(mid_r[:, :220], "RGBA"), (0, 4))
    pv.alpha_composite(Image.fromarray(tail_r, "RGBA"), (220, 4))
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    pv.resize((pv.width * 3, pv.height * 3), Image.NEAREST).save(PREVIEW)
    print("ok: flag-mid", mid_r.shape[1::-1], "flag-tail", tail_r.shape[1::-1], "→", PREVIEW)


if __name__ == "__main__":
    main()
