#!/usr/bin/env python3
"""Teczki Kręgów i druki zleceń – ekran wyboru poziomu (Grafik, 22.12.2026 – ROBOCZE).

Wyjście (assets/ui/level_select/), teczki i dokument z marginesem M = 12 px na cień:
  level_folder.png        364×412 – otwarta teczka: ciemny, zgaszony karton, zakładka po lewej,
  level_folder_doc.png    178×174 – dokument schowany w teczce; gra rysuje go pod spodem i wysuwa u góry po prawej,
  level_folder_sealed.png 364×412 – teczka zaplombowana: ciemny karton, sznur na krzyż przez środek,
  level_order_sheet{,_2,_3}.png 540×812 – druk zlecenia poziomu 1/2/3: papier i bordowy pasek wspólny z drukami
                          UNDEVIL INC. (gen_work_form.Form), góra i dół wyrwane, każdy druk inaczej; bez tekstów i cienia,
  level_order_foot.png    540×206 – stopka: przerywane pole na pieczątkę (bez kreski i rekordu, autor 24.12.2026); na otwartych,
  level_photo_edge_{1,2,3}.png 506×432 – obszarpany brzeg zdjęcia (margines EDGE_M): na zewnątrz rozdarcia papier
                          druku z tego samego miejsca, na linii jasne włókna, w środku pusto. Kładziony na zdjęcie.
Teksty, mini art, pieczątki i kłódkę rysuje gra.
Użycie: python3 art/v3/gen_level_orders.py
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets/ui/level_select"
M = 12


def noise(w, h, s, seed):
    g = np.random.default_rng(seed).random((int(h / s) + 4, int(w / s) + 4)).astype(np.float32)
    return cv2.resize(g, None, fx=s, fy=s, interpolation=cv2.INTER_CUBIC)[:h, :w]


def fbm(w, h, s, seed, octaves=4):
    v, a, tot = 0, 1.0, 0.0
    for k in range(octaves):
        v = v + a * noise(w, h, max(1.5, s / 2 ** k), seed + k * 13)
        tot += a
        a *= 0.55
    return v / tot


def grid(w, h):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return xx, yy


def box(xx, yy, x0, y0, x1, y1):
    """Odległość do środka prostokąta (dodatnia w środku)."""
    return np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy))


def over(dst, src_rgb, src_a):
    """Nakłada kolor z kryciem na [rgb, a] (alfa prosta)."""
    rgb, a = dst
    out = src_a + a * (1 - src_a)
    k = np.where(out > 1e-4, src_a / np.maximum(out, 1e-4), 0)[..., None]
    return src_rgb * k + rgb * (1 - k), out


def shadow(a, dx=5, dy=7, blur=3.0, k=0.62):
    s = cv2.warpAffine(a, np.float32([[1, 0, dx], [0, 1, dy]]), (a.shape[1], a.shape[0]))
    return cv2.GaussianBlur(s, (0, 0), blur) * k


def save(name, layers, shape):
    dst = (np.zeros(shape + (3,), np.float32), np.zeros(shape, np.float32))
    for rgb, a in layers:
        dst = over(dst, np.asarray(rgb, np.float32) * np.ones(shape + (3,), np.float32), np.clip(a, 0, 1))
    img = np.dstack([np.clip(dst[0], 0, 1), np.clip(dst[1], 0, 1)])
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / name, optimize=True)
    print(name)


def card(w, h, d, tint, seed, lum=1.0):
    """Karton: włókna, przetarcia na krawędzi, światło z góry-lewej."""
    f = fbm(w, h, 110, seed)
    fine = noise(w, h, 2, seed + 1) * 0.5 + noise(w, h, 6, seed + 2) * 0.5
    v = 0.86 + 0.30 * (f - 0.5) + 0.10 * (fine - 0.5)
    v *= 1 - 0.30 * np.exp(-np.clip(d, 0, None) / 26)
    v = v + 0.20 * np.exp(-((d - 1.5) / 1.3) ** 2)  # jaśniejsze przetarcie krawędzi
    xx, yy = grid(w, h)
    v *= 1.08 - 0.20 * (xx / w * 0.4 + yy / h * 0.6)
    return (v * lum)[..., None] * np.array(tint, np.float32)


def folder(sealed):
    w, h = 340 + 2 * M, 388 + 2 * M
    xx, yy = grid(w, h)
    wob = 1.6 * (noise(w, h, 22, 5) - 0.5)
    tab = np.minimum(box(xx, yy, M + 10, M, M + 156, M + 60), (xx - M - 10) * 0.8 + (yy - M) * 0.6 - 5)
    tab = np.minimum(tab, (M + 156 - xx) * 0.8 + (yy - M) * 0.6 - 5)
    body = box(xx, yy, M, M + 32, M + 340, M + 388) + wob
    back = np.maximum(tab, body)
    a = np.clip(back / 1.2, 0, 1)
    tint = (0.30, 0.285, 0.33) if sealed else (0.285, 0.225, 0.24)
    layers = [((0, 0, 0), shadow(a)), (card(w, h, back, tint, 41 if sealed else 31), a)]
    if not sealed:
        layers.append(((0.08, 0.05, 0.06), 0.45 * np.exp(-((yy - M - 36) / 1.4) ** 2) * a))
    else:
        for c0, ax in ((M + 170, xx), (M + 210, yy)):  # sznur na krzyż
            d = np.abs(ax - c0)
            other = yy if ax is xx else xx
            on = a * np.clip(body, 0, 1)
            layers.append(((0, 0, 0), 0.5 * np.clip((9 - np.abs(ax - c0 - 3)) / 4, 0, 1) * on))
            tw = 0.5 + 0.5 * np.sin((other + (ax - c0) * 1.4) * 0.75)
            rope = (0.34 + 0.30 * tw) * np.clip(1 - (d / 6.5) ** 2, 0, 1) ** 0.5
            layers.append((rope[..., None] * np.array([1.0, 0.80, 0.76]), np.clip(5.5 - d, 0, 1) * on))
    save("level_folder_sealed.png" if sealed else "level_folder.png", layers, (h, w))


def doc():
    """Kartka z zapisanymi wierszami; dół chowa się za okładką."""
    w, h = 154 + 2 * M, 150 + 2 * M
    xx, yy = grid(w, h)
    d = box(xx, yy, M, M, M + 154, M + 150) + 1.2 * (noise(w, h, 14, 61) - 0.5)
    a = np.clip(d / 1.2, 0, 1)
    layers = [((0, 0, 0), shadow(a)), (card(w, h, d, (0.60, 0.50, 0.49), 62), a)]
    for k, n in enumerate((60, 126, 112, 122, 90, 118)):  # nagłówek i wiersze pisma
        y0 = M + 9 + k * 9
        on = np.clip(box(xx, yy, M + 14, y0, M + 14 + n, y0 + (4 if k == 0 else 2)), 0, 1)
        gaps = 1.0 if k == 0 else (noise(w, h, 7, 70 + k) > 0.30)
        layers.append(((0.35, 0.10, 0.12) if k == 0 else (0.16, 0.13, 0.15), 0.8 * on * gaps))
    save("level_folder_doc.png", layers, (h, w))


SHEET = (540, 812)
BAND = (32, 64)  # bordowy pasek, wiersze od–do = LevelOrderForm.BAND
PHOTO = (28, 80, 518, 496)  # = LevelOrderForm.PHOTO
FIELD = (278, 652, 486, 770)  # pole pieczątki = LevelOrderForm.STAMP
FOOT = 206
EDGE_M = 8


def ripped(n, seed, deep):
    """Brzeg oderwanego papieru długości `n`: (głębokość druku, szerokość odsłoniętych włókien) w px. Odcinki prawie
    proste przeplatają się z poszarpanymi, do tego kilka szerokich wyrw o nierównych bokach."""
    rng = np.random.default_rng(seed)
    t = np.arange(n, dtype=np.float64)

    def wave(step, smooth=True):
        k = rng.random(int(n / step) + 4)
        u = t / step + rng.random()
        i, f = u.astype(int), u % 1
        f = f * f * (3 - 2 * f) if smooth else f
        return k[i] * (1 - f) + k[i + 1] * f

    rough = np.clip(wave(74) * 1.9 - 0.55, 0.06, 1.0)  # gdzie papier puścił równo, a gdzie się szarpał
    prof = 2.6 * wave(170) + 1.6 * wave(48)
    prof += rough * (3.4 * wave(19, False) + 2.0 * wave(7, False) + 1.3 * wave(2.6, False))
    at = rng.uniform(0.04, 0.16)
    while at < 0.97:  # wyrwy: jeden bok stromy, drugi łagodny, w środku strzępy
        l, r = rng.uniform(7, 26), rng.uniform(26, 88)
        if rng.random() < 0.5:
            l, r = r, l
        u = t - at * n
        bite = np.where(u < 0, np.clip(1 + u / l, 0, 1), np.clip(1 - u / r, 0, 1)) ** rng.uniform(1.1, 1.9)
        prof += rng.uniform(0.25, 1.0) ** 1.4 * (deep * bite * (0.8 + 0.4 * wave(11, False))
                                                       + 2.6 * bite ** 0.5 * wave(4, False))
        at += rng.uniform(0.10, 0.30)
    core = 0.7 + 4.6 * np.clip(wave(33) * 1.5 - 0.35, 0, 1) * (0.45 + 0.8 * wave(4, False)) + 0.9 * wave(2, False)
    return prof, core


def torn_ends(img, level, bottom=1.0):
    """(Od 02.01.2027 w grze są druki z gen_forms_flat.py – wariant C; ta funkcja daje tylko ich podkład do archiwum.)
    Oderwana góra i dół druku; każdy poziom ma własny brzeg. `bottom` < 1 – łagodniej wyrwany dół."""
    h, w = img.height, img.width
    arr = np.asarray(img).astype(np.float32) / 255.0
    rgb, a = arr[..., :3], arr[..., 3]
    yy = np.arange(h, dtype=np.float32)[:, None] + 0.5
    ends = []
    for k, dist in enumerate((yy - 1.0, h - 9.0 - yy)):
        prof, core = ripped(w, 900 + level * 31 + k * 7, 7.5 if k == 0 else 11.0)
        prof = np.minimum(prof, 15.5 if k == 0 else 26.0)  # nad bordowym paskiem zostaje papier
        if k == 1:
            prof, core = prof * bottom, core * bottom ** 0.5
        ends.append((dist - prof[None, :].astype(np.float32), core[None, :].astype(np.float32)))
    face = np.minimum(*[d - c for d, c in ends])  # zadrukowana warstwa
    ply = np.minimum(*[d for d, _ in ends])  # rdzeń papieru – wystaje spod druku
    on = np.clip(face + 0.5, 0, 1)[..., None]
    grain = (0.93 + 0.16 * (noise(w, h, 2, 960 + level) - 0.5))[..., None]
    rim = np.array([1.0, 0.965, 0.93], np.float32) * grain * (1 - 0.20 * np.exp(-np.clip(ply, 0, None) / 1.1))[..., None]
    lip = 1 - 0.30 * np.exp(-np.abs(face) / 1.3) - 0.10 * np.exp(-np.clip(face, 0, None) / 9.0)  # podwinięty druk
    rgb = np.where(on > 0, rgb * lip[..., None], rgb) * on + rim * (1 - on)
    fray = (noise(w, h, 1.6, 980 + level) - 0.5) * 1.1  # drobne postrzępienie
    out = np.dstack([np.clip(rgb, 0, 1), a * np.clip(ply + fray + 0.5, 0, 1)])
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")


def sheet_name(level):
    return "level_order_sheet.png" if level == 1 else f"level_order_sheet_{level}.png"


def sheets():
    import gen_work_form as wf

    w, h = SHEET
    wf.XM = 22  # linia marginesu i pasek bliżej lewej krawędzi niż na drukach Alembiku

    class Order(wf.Form):
        BAND = BAND  # niżej i wyższy niż na pozostałych drukach (autor 23.12.2026)
        TOP = BOT = -14  # bez perforacji – górę i dół wyrywa torn_ends

        def __init__(self):
            super().__init__(w, 171, False)
            self.HT, self.HB = h, -60  # bez linijek i stopki – na środku jest zdjęcie, tytuł i opis

    img = Order().paper(h)
    foot = Image.new("RGBA", (w, FOOT), (0, 0, 0, 0))
    d = ImageDraw.Draw(foot)
    wf.Form._dashes(d, FIELD[0], FIELD[1] - h + FOOT, FIELD[2], FIELD[3] - h + FOOT)
    a = np.asarray(foot.getchannel("A")) * np.clip(0.62 + 0.5 * noise(w, FOOT, 2, 178), 0, 1)  # nierówny druk
    foot.putalpha(Image.fromarray(a.astype(np.uint8)))
    foot.save(OUT / "level_order_foot.png", optimize=True)
    print("level_order_foot.png")
    for level in (1, 2, 3):
        torn_ends(img, level).save(OUT / sheet_name(level), optimize=True)
        print(sheet_name(level))
    return img


def tear(w, h, seed):
    """Odległość do środka od nierównej linii rozdarcia (dodatnia na zdjęciu) dla pola z marginesem EDGE_M."""
    xx, yy = grid(w, h)
    rng = np.random.default_rng(seed)
    out = np.full((h, w), 1e3, np.float32)
    for k, (d, n) in enumerate(((xx, h), (yy, w), (w - 1 - xx, h), (h - 1 - yy, w))):
        t = np.arange(n)
        prof = np.zeros(n)
        for step, amp in ((90, 6.0), (26, 4.5), (9, 2.6), (3, 1.5)):
            knots = rng.random(n // step + 3)
            prof += amp * np.interp(t / step, np.arange(len(knots)), knots)
        for _ in range(3):  # głębsze naddarcia
            c, r = rng.uniform(0.08, 0.92) * n, rng.uniform(7, 16)
            prof += rng.uniform(4, 9) * np.clip(1 - np.abs(t - c) / r, 0, 1) ** 1.4
        prof += EDGE_M
        out = np.minimum(out, d - (prof[:, None] if k % 2 == 0 else prof[None, :]))
    return out


def photo_edge(paper, n):
    x0, y0, x1, y1 = PHOTO
    w, h = x1 - x0 + 2 * EDGE_M, y1 - y0 + 2 * EDGE_M
    rgb = np.asarray(paper.convert("RGB").crop((x0 - EDGE_M, y0 - EDGE_M, x1 + EDGE_M, y1 + EDGE_M))) / 255.0
    d = tear(w, h, 400 + n * 17)
    fibre = 1.4 + 5.2 * np.clip(noise(w, h, 13, 500 + n), 0, 1) * np.clip(noise(w, h, 4, 520 + n), 0, 1) ** 0.5  # odsłonięte włókna odbitki
    print_a = np.clip(d + 0.5, 0, 1)
    cast = cv2.GaussianBlur(cv2.warpAffine(print_a, np.float32([[1, 0, 2], [0, 1, 3]]), (w, h)), (0, 0), 2.0)
    rgb = rgb * (1 - 0.42 * cast[..., None])
    rim = (0.90 + 0.12 * (noise(w, h, 2, 540 + n) - 0.5))[..., None] * np.array([1.0, 0.965, 0.935])
    rgb = rgb * (1 - print_a[..., None]) + rim * print_a[..., None]
    a = 1 - np.clip(d - fibre + 0.5, 0, 1)
    img = np.dstack([np.clip(rgb, 0, 1), a])
    name = f"level_photo_edge_{n}.png"
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / name, optimize=True)
    print(name)


if __name__ == "__main__":
    folder(False)
    folder(True)
    doc()
    order = sheets()
    for level in (1, 2, 3):
        photo_edge(order, level)
