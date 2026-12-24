#!/usr/bin/env python3
"""Prawy panel Piwnicy v6 (14.12.2026) z obrazu autora `art/boczny.png` (869×1810, gotycki automat
z dźwignią, puste wnęki 3×3, pusta tabliczka czasu, ikony walut bez liczb).

Obraz skalowany do wysokości 1080 (519 px szer.). Ikony walut przesunięte w górę ramki, żeby pod nimi zmieściła się
liczba rysowana przez grę. Wnęki 3×3 puste – ikony kategorii rysuje gra (CategoryCard). Wyjście:
assets/ui/side_panel/v6/side-panel-{frame,top,fill,bottom}.png + side-panel-slots.json (sloty w px panelu).

16.12.2026 (automat w prawym panelu): wnęki 3×3 = okna bębnów (`reel_0`…`reel_8`, wierszami, `_reels: true`).
Wajcha wycięta z ramy: drążek `side-panel-lever.png` i gałka `side-panel-lever-knob.png` (przezroczyste tło, ten
sam przeskalowany obraz co rama – piksele się pokrywają), miejsce po niej zamalowane tłem ściany (dyfuzja + splot
znormalizowany dla niskich częstotliwości, faktura z sąsiedniego fragmentu ściany). Sloty: `lever_rod`,
`lever_knob` (pozycje wycinków), `lever_pivot` ([x, y, 0, 0] – dół drążka, oś pociągnięcia), `lever` (obszar klikania:
ramię + koło).

17.12.2026 (3 zakładki pod licznikami): korona ze środkowego łuku zamalowana fragmentem ściany z lewego łuku
(te same wysokości), trzy łuki = przyciski zakładek MACHINES / SHOP / SOON (`tab_machines`, `tab_shop`, `tab_soon` –
wnętrze łuku; tabliczkę z napisem pod łukiem i ikonę w łuku rysuje gra, PanelTabs).

18.12.2026 (paleta): wyjście ściśle w 21 tokenach, alfa 0/255 (pal_quant.nearest_split, dopasowanie jasnością):
kamień i metal w rampie szarości (`FRAME_BASE`), czerwone piksele (sztandary, kropla krwi) w rampie bordo
(`FRAME_WARM`, bez `alarm`) – bez ditheru (źródło to już pixel art; raster dodawał ziarno). Podgląd całości
(`side-panel-frame.png`) trafia do art/previews/, nie do assets/.

24.12.2026: gra czyta ramę bez łuków (`*-wall.png`) i sloty zakładek z art/v3/gen_side_panel_tabs.py – uruchom go po tym
skrypcie (tu powstaje dawny układ slotów `tab_*`).

Użycie: python3 art/v3/gen_side_panel_v6.py [ścieżka_do_obrazu]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pal_quant import nearest_split  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SRC = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "art/boczny.png"
OUT = ROOT / "assets/ui/side_panel/v6"
H = 1080
TOP_H, FILL_H = 956, 24
PREVIEW = ROOT / "art/previews"
# Paleta ramy (18.12.2026): rampa kamienia / metalu i rampa czerwieni (próg R − G).
FRAME_BASE = ["void-deep", "iron-shadow", "void", "pause-stripe", "void-2", "wall-seam", "panel", "ash-light",
              "flesh-dark", "flesh", "bone-shade", "bone"]
FRAME_WARM = ["void-deep", "scab-deep", "scab-dark", "scab", "blood", "flesh-dark", "flesh"]  # bez alarm (zagrożenie)
FRAME_WARM_THR, FRAME_WARM_SAT, FRAME_WARM_GAIN = 14, 0.25, 0.8  # gain: sztandary bordo, nie krzykliwa czerwień


def quant(im: Image.Image) -> Image.Image:
    return nearest_split(im, FRAME_BASE, FRAME_WARM, FRAME_WARM_THR, FRAME_WARM_SAT, FRAME_WARM_GAIN)


# 18.12.2026 (uwaga autora: „poprzednie kolory flag były lepsze, bardziej pasowały”): sztandary zostają w pikselach
# obrazu źródłowego (przygaszony fioletowo-karminowy bordo – tej barwy nie ma wśród 21 tokenów; rampa scab/blood
# dawała czystą, krzykliwą czerwień). Maska: czerwone piksele (ten sam próg co FRAME_WARM) w prostokątach sztandarów
# [x0, y0, x1, y1] w px ramy 519×1080, domknięta (fałdy w cieniu). Reszta ramy ściśle w tokenach.
FLAG_KEEP_SRC = True
FLAG_BOXES = [(40, 190, 108, 432), (412, 190, 480, 432), (36, 630, 102, 852), (418, 630, 482, 852)]


def keep_flags(raw: Image.Image, q: Image.Image) -> tuple:
    """Zwraca (rama z oryginalnymi sztandarami, liczba pikseli spoza palety)."""
    from scipy import ndimage
    a = np.asarray(raw.convert("RGBA")).astype(int)
    out = np.asarray(q).copy()
    rg = a[..., 0] - a[..., 1]
    red = (rg > FRAME_WARM_THR) & (rg > FRAME_WARM_SAT * np.maximum(a[..., 0], 1))
    box = np.zeros(red.shape, bool)
    for x0, y0, x1, y1 in FLAG_BOXES:
        box[y0:y1, x0:x1] = True
    m = ndimage.binary_fill_holes(ndimage.binary_closing(red & box, iterations=2)) & box & (a[..., 3] > 0)
    out[m, :3] = a[m, :3]
    out[m, 3] = 255
    return Image.fromarray(out.astype(np.uint8), "RGBA"), int(m.sum())

# Ikony walut w pikselach źródła (x0, y0, x1, y1) i przesunięcie w górę.
CUR_ICONS = [(225, 1200, 310, 1305), (393, 1200, 478, 1305), (548, 1195, 658, 1310)]
CUR_LIFT = 26
# 18.12.2026 (prośba autora: ikony walut w stylu ikon zakładek, mniejsze): ikony NIE są wpieczone w ramę – ramki
# walut puste (zamalowane fakturą wnętrza), ikony rysuje gra (ResourceRowJ4, art/v3/gen_panel_cur_icons.py).
# True – dawny wygląd (ikony źródła przesunięte o CUR_LIFT w górę).
CUR_BAKE = False
CUR_GROW = 3  # margines zamalowania wokół ikony (px źródła)
CUR_TEX_H = 24  # pas faktury wnętrza pod ikoną (px źródła)

# Sloty w pikselach źródła [x, y, w, h]; skalowane do panelu.
SLOTS_SRC = {
    "hourglass": [330, 120, 210, 190],  # łuk z czaszką – bez klepsydry (_no_hourglass), podpowiedź czasu
    "timer": [282, 1032, 307, 87],  # 18.12 v4: = ciemne wnętrze tabliczki (168, 616, 183×52 px ramy) – wyśrodkowanie
    "cur_blood": [190, 1278, 158, 62],
    "cur_souls": [358, 1278, 158, 62],
    "cur_slots": [525, 1278, 162, 62],
    "years_strip": [200, 1356, 476, 18],
    "envelopes": [192, 412, 146, 170],
    "helpers": [358, 412, 148, 170],
    "build": [526, 412, 147, 170],
    "schematics": [192, 598, 146, 164],
    "perk_tree": [358, 598, 148, 164],
    "demon": [526, 598, 147, 164],
    "backroom": [358, 778, 148, 167],
}
# Okna bębnów 3×3 (wierszami) – te same wnęki co kategorie; lewy i prawy dolny z siatki kolumn/wierszy.
REEL_SRC = [
    [192, 412, 146, 170], [358, 412, 148, 170], [526, 412, 147, 170],
    [192, 598, 146, 164], [358, 598, 148, 164], [526, 598, 147, 164],
    [192, 778, 146, 167], [358, 778, 148, 167], [526, 778, 147, 167],
]
# Wajcha w pikselach źródła: gałka (środek, promień do zewnętrznej krawędzi obrysu), drążek (kapsuła od T do B,
# promień), margines zamalowania i obszar klikania (ramię + koło) [x, y, w, h].
KNOB_C, KNOB_R = (824.0, 685.0), 33.5
ROD_T, ROD_B, ROD_R = (814.5, 712.0), (776.5, 866.0), 14.0
FILL_GROW = 4
FILL_SIGMA = 18.0
FILL_DONOR_DX = (44, -44, 60, -60, 80)
LEVER_CLICK_SRC = [740, 630, 129, 340]
# Korona w środkowym łuku (x0, y0, x1, y1) – zamalowana tym samym pasem ściany z lewego łuku (przesunięcie w poziomie).
CROWN_SRC = (366, 1534, 500, 1648)  # z marginesem 10 px na wtopienie
CROWN_DONOR_DX = -175
# Wnętrza trzech łuków pod licznikami [x, y, w, h] – przyciski zakładek (PanelTabs).
TAB_SRC = {
    "tab_machines": [198, 1418, 120, 262],
    "tab_shop": [365, 1418, 138, 262],
    "tab_soon": [553, 1418, 117, 262],
}
# 18.12.2026 (autor: ikony zakładek „niżej, wyśrodkowane, bez napisów”): środek ŚWIATŁA każdego łuku w px ramy,
# zmierzony na gotowej ramie – x = oś ostrołuku (środek wnętrza w wierszach 852–900, nad kapitelami), y = środek
# PROSTOKĄTNEJ części światła: od nasady łuku (~892, ściany pionowe) do podstawy (~1004); geometryczny środek całego
# światła (926) był optycznie za wysoko przez zwężający się szczyt (autor 18.12.2026). Gra stawia tu środek ikony
# (`_tab_icon_c`, PanelTabButton).
TAB_ICON_C = {"tab_machines": [158, 948], "tab_shop": [260, 948], "tab_soon": [362, 948]}


def _lever_masks(w: int, h: int, grow: float) -> tuple:
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    knob = (xx - KNOB_C[0]) ** 2 + (yy - KNOB_C[1]) ** 2 <= (KNOB_R + grow) ** 2
    d = np.array(ROD_B) - np.array(ROD_T)
    t = np.clip(((xx - ROD_T[0]) * d[0] + (yy - ROD_T[1]) * d[1]) / (d ** 2).sum(), 0, 1)
    rod = (xx - ROD_T[0] - t * d[0]) ** 2 + (yy - ROD_T[1] - t * d[1]) ** 2 <= (ROD_R + grow) ** 2
    return knob, rod


def _gauss(arr: np.ndarray, sigma: float) -> np.ndarray:
    r = int(sigma * 3)
    k = np.exp(-np.arange(-r, r + 1) ** 2 / (2 * sigma * sigma))
    k /= k.sum()
    out = arr.astype(float)
    for ax in (0, 1):
        out = np.apply_along_axis(lambda v: np.convolve(v, k, mode="same"), ax, out)
    return out


def _fill_hole(a: np.ndarray, hole: np.ndarray) -> np.ndarray:
    """Zamalowanie dziury tłem: niskie częstotliwości (dyfuzja Laplace'a + splot znormalizowany), faktura (górne
    częstotliwości) z fragmentu ściany przesuniętego w poziomie (bez czerwieni sztandaru)."""
    h, w = hole.shape
    ys, xs = np.where(hole)
    y0, y1, x0, x1 = ys.min() - 2, ys.max() + 3, xs.min() - 2, xs.max() + 3
    sub = a[y0:y1, x0:x1].copy()
    hm = hole[y0:y1, x0:x1]
    sub[hm] = 0
    for _ in range(1500):
        p = np.pad(sub, ((1, 1), (1, 1), (0, 0)), mode="edge")
        sub[hm] = ((p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4)[hm]
    known = (~hole).astype(float)
    win = (slice(max(0, y0 - 60), min(h, y1 + 60)), slice(max(0, x0 - 60), min(w, x1 + 60)))
    kn = known[win][..., None]
    num = _gauss(a[win] * kn, FILL_SIGMA)
    den = _gauss(np.repeat(kn, 3, 2), FILL_SIGMA)
    nc = num / np.maximum(den, 1e-3)
    oy, ox = y0 - win[0].start, x0 - win[1].start
    low = 0.5 * sub + 0.5 * nc[oy:oy + (y1 - y0), ox:ox + (x1 - x0)]
    hf = a - _gauss_full(a)
    out = a.copy()
    for yy, xx in zip(*np.where(hm)):
        y, x = yy + y0, xx + x0
        v = low[yy, xx]
        for dx in FILL_DONOR_DX:
            if 0 <= x + dx < w and not hole[y, x + dx] and a[y, x + dx, 0] - a[y, x + dx, 2] < 12:
                v = v + hf[y, x + dx]
                break
        out[y, x] = v
    return out


def _gauss_full(a: np.ndarray) -> np.ndarray:
    from PIL import ImageFilter
    return np.array(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(float)


def _cut_lever(im: Image.Image) -> tuple:
    """Zwraca (rama bez wajchy, drążek RGBA, gałka RGBA) w rozmiarze źródła."""
    rgb = np.array(im.convert("RGB")).astype(float)
    h, w = rgb.shape[:2]
    knob, rod = _lever_masks(w, h, 0.0)
    rod = rod & ~knob
    hk, hr = _lever_masks(w, h, FILL_GROW)
    filled = _fill_hole(rgb, hk | hr)
    base = np.array(im)
    frame = base.copy()
    frame[..., :3] = np.clip(filled, 0, 255).astype(np.uint8)
    parts = []
    for m in (rod, knob):
        p = base.copy()
        p[..., 3] = np.where(m, 255, 0).astype(np.uint8)
        p[~m, :3] = 0
        parts.append(Image.fromarray(p, "RGBA"))
    return Image.fromarray(frame, "RGBA"), parts[0], parts[1]


def _patch_crown(im: Image.Image) -> Image.Image:
    """Korona → pas ściany z lewego łuku: jasność dopasowana do obwódki dziury, brzegi wtopione (rampa 8 px)."""
    a = np.array(im).astype(float)
    x0, y0, x1, y1 = CROWN_SRC
    dx, f = CROWN_DONOR_DX, 8
    don = a[y0:y1, x0 + dx:x1 + dx, :3]
    ring = np.concatenate([a[y0 - f:y0, x0:x1, :3].reshape(-1, 3), a[y1:y1 + f, x0:x1, :3].reshape(-1, 3),
                           a[y0:y1, x0 - f:x0, :3].reshape(-1, 3), a[y0:y1, x1:x1 + f, :3].reshape(-1, 3)])
    dring = np.concatenate([a[y0 - f:y0, x0 + dx:x1 + dx, :3].reshape(-1, 3), a[y1:y1 + f, x0 + dx:x1 + dx, :3].reshape(-1, 3),
                            a[y0:y1, x0 + dx - f:x0 + dx, :3].reshape(-1, 3), a[y0:y1, x1 + dx:x1 + dx + f, :3].reshape(-1, 3)])
    don = don + (ring.mean(0) - dring.mean(0))
    yy, xx = np.mgrid[0:y1 - y0, 0:x1 - x0]
    edge = np.minimum(np.minimum(yy, y1 - y0 - 1 - yy), np.minimum(xx, x1 - x0 - 1 - xx))
    w = np.clip(edge / f, 0, 1)[..., None]
    # rampa tylko poza koroną (prostokąt z marginesem 10 px)
    a[y0:y1, x0:x1, :3] = w * don + (1 - w) * a[y0:y1, x0:x1, :3]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def median_color(im: Image.Image, box: tuple) -> tuple:
    px = sorted(im.crop(box).getdata(), key=lambda c: sum(c[:3]))
    return px[len(px) // 2]


def _clear_cur_icons(im: Image.Image) -> Image.Image:
    """Ikony walut → wnętrze ramki: niskie częstotliwości z dyfuzji Laplace'a (tylko z brzegu dziury – bez ciemnych
    przegródek ramki), faktura (górne częstotliwości) z pasa wnętrza tuż pod ikoną, odbijanego w pionie."""
    from scipy import ndimage
    rgb = np.array(im.convert("RGB")).astype(float)
    hf = rgb - _gauss_full(rgb)
    out = rgb.copy()
    for x0, y0, x1, y1 in CUR_ICONS:
        bg = np.array(median_color(im, (x0, y1 + 2, x1, y1 + 10))[:3], float)
        hole = np.zeros(rgb.shape[:2], bool)
        hole[y0:y1, x0:x1] = np.abs(rgb[y0:y1, x0:x1] - bg).sum(-1) > 24
        hole = ndimage.binary_dilation(hole, iterations=CUR_GROW)
        ys, xs = np.where(hole)
        by0, by1, bx0, bx1 = ys.min() - 1, ys.max() + 2, xs.min() - 1, xs.max() + 2
        sub = rgb[by0:by1, bx0:bx1].copy()
        hm = hole[by0:by1, bx0:bx1]
        sub[hm] = bg
        for _ in range(1500):
            p = np.pad(sub, ((1, 1), (1, 1), (0, 0)), mode="edge")
            sub[hm] = ((p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4)[hm]
        band = hf[by1 + 1:by1 + 1 + CUR_TEX_H, bx0:bx1]
        tile = np.concatenate([band, band[::-1]], 0)
        reps = (by1 - by0) // tile.shape[0] + 1
        tex = np.tile(tile, (reps, 1, 1))[:by1 - by0]
        sub[hm] = sub[hm] + tex[hm]
        out[by0:by1, bx0:bx1] = sub
    res = np.array(im)
    res[..., :3] = np.clip(out, 0, 255).astype(np.uint8)
    return Image.fromarray(res, "RGBA")


# 22.12.2026 (autor: „w środkowym łuku dziwny kwadrat”): łata po koronie zostawiała ciemniejszy prostokąt z fałszywą
# krawędzią z lewej. Proste ściany środkowej wnęki (px ramy) = lewa połowa z prawego łuku, prawa z lewego (ta sama
# strona kolumny, więc ten sam cień); brzegi góra/dół i szew środka wtopione losowym ditherem, bez nowych kolorów.
NICHE = (216, 906, 304, 992)  # x0, y0, x1, y1
NICHE_SRC_L, NICHE_SRC_R = 328, 194  # lewa krawędź wnęki prawego łuku; prawa krawędź (wyłącznie) lewego
NICHE_FADE = 9


def _fix_shop_niche(im: Image.Image) -> Image.Image:
    a = np.array(im)
    x0, y0, x1, y1 = NICHE
    w, mid = x1 - x0, (x1 - x0) // 2
    band = a[y0:y1]
    don = np.zeros((y1 - y0, w, a.shape[2]), a.dtype)
    lsrc = band[:, NICHE_SRC_L:NICHE_SRC_L + mid + 8]
    rsrc = band[:, NICHE_SRC_R - (w - mid) - 8:NICHE_SRC_R]
    rng = np.random.default_rng(22)
    yy, xx = np.mgrid[0:y1 - y0, 0:w]
    left = xx < mid + (rng.random(xx.shape) - 0.5) * 16
    don[:, :mid + 8] = np.where(left[:, :mid + 8, None], lsrc, don[:, :mid + 8])
    tail = ~left[:, mid - 8:]
    don[:, mid - 8:] = np.where(tail[..., None], rsrc, don[:, mid - 8:])
    edge = np.minimum(yy, y1 - y0 - 1 - yy)
    use = rng.random(xx.shape) < (edge + 1) / NICHE_FADE
    # głowice i bazy kolumn wystają w światło – tam (jasny kamień oryginału przy brzegu) bez zmian
    side = (xx < 9) | (xx >= w - 9)
    use &= ~(side & (edge < NICHE_FADE + 4))
    a[y0:y1, x0:x1][use] = don[use]
    return Image.fromarray(a, im.mode)


def main() -> None:
    im = Image.open(SRC).convert("RGBA")
    if not CUR_BAKE:
        im = _clear_cur_icons(im)
    for x0, y0, x1, y1 in (CUR_ICONS if CUR_BAKE else []):
        icon = im.crop((x0, y0, x1, y1))
        bg = median_color(im, (x0, y1 + 2, x1, y1 + 10))
        im.paste(bg, (x0, y0, x1, y1))
        mask = Image.eval(icon.convert("L"), lambda v: 255 if v > 0 else 0)
        # tło ramki nie jest przezroczyste – wycinamy tylko piksele odbiegające od tła
        diff = [255 if sum(abs(a - b) for a, b in zip(p[:3], bg[:3])) > 24 else 0 for p in icon.getdata()]
        mask.putdata(diff)
        im.paste(icon, (x0, y0 - CUR_LIFT), mask)
    im = _patch_crown(im)
    im, rod, knob = _cut_lever(im)
    s = H / im.height
    w = round(im.width * s)
    raw = im.resize((w, H), Image.LANCZOS)
    big = quant(raw)
    if FLAG_KEEP_SRC:
        big, n_flag = keep_flags(raw, big)
        print(f"sztandary z obrazu źródłowego: {n_flag} px poza paletą")
    big = _fix_shop_niche(big)
    OUT.mkdir(parents=True, exist_ok=True)
    lever_slots = {}
    for name, part in (("lever_rod", rod), ("lever_knob", knob)):
        sp = part.resize((w, H), Image.LANCZOS)
        bb = sp.getbbox()  # ramka z miękkiej alfy (przed kwantyzacją) – sloty i rozmiary jak dotąd
        quant(sp.crop(bb)).save(OUT / ("side-panel-lever.png" if name == "lever_rod" else "side-panel-lever-knob.png"))
        lever_slots[name] = [bb[0], bb[1], bb[2] - bb[0], bb[3] - bb[1]]
    PREVIEW.mkdir(parents=True, exist_ok=True)
    big.save(PREVIEW / "side-panel-frame.png")
    big.crop((0, 0, w, TOP_H)).save(OUT / "side-panel-top.png")
    big.crop((0, TOP_H - FILL_H, w, TOP_H)).save(OUT / "side-panel-fill.png")
    big.crop((0, TOP_H, w, H)).save(OUT / "side-panel-bottom.png")
    slots = {k: [round(v * s) for v in r] for k, r in SLOTS_SRC.items()}
    for i, r in enumerate(REEL_SRC):
        slots["reel_%d" % i] = [round(v * s) for v in r]
    for k, r in TAB_SRC.items():
        slots[k] = [round(v * s) for v in r]
    slots["_tab_icon_c"] = TAB_ICON_C
    slots.update(lever_slots)
    slots["lever_pivot"] = [round(ROD_B[0] * s, 1), round(ROD_B[1] * s, 1), 0, 0]
    slots["lever_knob_c"] = [round(KNOB_C[0] * s, 1), round(KNOB_C[1] * s, 1), 0, 0]
    slots["lever"] = [round(v * s) for v in LEVER_CLICK_SRC]
    slots["_reels"] = True
    slots["_note"] = "wygenerowane przez art/v3/gen_side_panel_v6.py – [x, y, w, h] względem lewego górnego rogu panelu"
    slots["_width"] = w
    slots["_baked_cur_icons"] = CUR_BAKE
    slots["_no_hourglass"] = True
    slots["_pieces"] = {"top_h": TOP_H, "fill_h": FILL_H, "bottom_h": H - TOP_H}
    (OUT / "side-panel-slots.json").write_text(json.dumps(slots, indent=1, ensure_ascii=False) + "\n")
    print(f"{w}×{H} → {OUT}")


if __name__ == "__main__":
    main()
