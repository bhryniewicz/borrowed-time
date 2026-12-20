#!/usr/bin/env python3
"""Ikony walut prawego panelu v6 (Krew · Dusze · Gniazda), 18.12.2026 – prośba autora: „w stylu ikon zakładek”
(art/v3/gen_panel_tab_icons.py: bryły ze światłem z lewej-góry, zrzut do siatki malarskich pikseli jak ofiary,
ŚCIŚLE 21 tokenów, alfa 0/255, obrys 1 px `void`) i „trochę mniejsze – większy odstęp od góry ramki”.

Dawniej ikony były wpieczone w ramę (`_baked_cur_icons`); od 18.12 rama ma puste ramki walut
(art/v3/gen_side_panel_v6.py), a ikony rysuje ResourceRowJ4 – siatka 22×24 ×2 (Nearest) = 44×48 px ekranu
(dawne ikony ok. 32–58 × 52–60 px).

Ikony:
* blood – gruba kropla krwi z blikiem i małą kroplą odrywającą się z boku (rampa krwi);
* soul  – blada dusza-płomyk (szkło/kość, nie zieleń – zieleń tylko łaska) z dwoma ciemnymi oczodołami;
* slots – żelazna zębatka z piastą na kościanej śrubie (Gniazda Maszyn).
Placeholder do podmiany na grafikę z ComfyUI.

18.12.2026 v4 (uwagi autora): mniej kolorów – każda ikona to 3 tokeny materiału (cień · bryła · światło) + obrys
`void`, bez ditheru i bez wtrąceń innych materiałów (renderer `flat`: światło z lewej-góry, progi zamiast szumu).
* blood – kropla w rampie scab · blood + blik bone-shade, bez osobnej kropelki;
* soul  – dusza ZIELONA (grace-dark · grace · bone-shade), oczodoły i usta `void`;
* slots – prosta żelazna zębatka jak dawna (wypalona w ramie): bez piasty i krwi, otwór w środku pusty (widać tło
  okienka), rampa panel · ash-light · flesh-dark.

Wyjście: assets/ui/side_panel/v6/cur/cur-<id>.png + podgląd art/previews/panel_cur_icons.png (×4).
Użycie: python3 art/v3/gen_panel_cur_icons.py
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_panel_tab_icons as T  # noqa: E402

ROOT = T.ROOT
OUT = ROOT / "assets/ui/side_panel/v6/cur"
PREVIEW = ROOT / "art/previews/panel_cur_icons.png"
# siatka mniejsza niż zakładki (32×36) – moduł T czyta te globalne przy renderze
T.LW, T.LH = 22, 24
T.W, T.H = T.LW * T.SS, T.LH * T.SS
K = 1.1  # kształty opisane na siatce 20×22, rysowane ×K (siatka 22×24)


def poly(pts, s):
    return T.poly(pts, s * K)


def ell(cx, cy, rx, ry, s):
    return T.ell(cx, cy, rx, ry, s * K)


def blood() -> "T.Canvas":
    c = T.Canvas()

    def drop(d, s):
        d.polygon(poly([(10.0, 1.2), (12.4, 6.0), (15.6, 11.0), (5.4, 11.0), (7.6, 6.0)], s), fill=255)
        d.ellipse(ell(10.0, 14.4, 6.6, 6.4, s), fill=255)

    c.part("blood", drop, bevel=2.6, gloss=0.9, bias=0.30)

    def side_drop(d, s):
        d.ellipse(ell(17.6, 19.4, 1.4, 1.7, s), fill=255)
        d.polygon(poly([(16.9, 18.4), (17.6, 16.4), (18.3, 18.4)], s), fill=255)

    c.part("blood", side_drop, bevel=1.0, gloss=0.6, bias=0.20)

    def shine(d, s):  # blik na lewej-górnej ściance
        d.ellipse(ell(7.6, 12.2, 1.1, 2.0, s), fill=255)

    c.part("bone", shine, bevel=0.4, flat=0.6, bias=0.2)
    return c


def soul() -> "T.Canvas":
    c = T.Canvas()

    def wisp(d, s):  # płomyk: zaokrąglony dół, falujący szpic przechylony w prawo
        d.ellipse(ell(9.6, 14.6, 6.4, 6.2, s), fill=255)
        d.polygon(poly([(3.4, 14.0), (5.0, 8.2), (8.4, 5.0), (10.0, 1.0), (11.2, 4.6), (14.4, 3.2), (13.6, 7.4),
                        (16.0, 11.0), (15.8, 14.0)], s), fill=255)
        d.polygon(poly([(4.6, 18.0), (3.0, 21.0), (7.4, 19.6)], s), fill=255)  # strzęp ogona

    c.part("glass", wisp, bevel=2.4, gloss=0.7, bias=0.30)

    def eyes(d, s):
        d.ellipse(ell(7.4, 13.0, 1.3, 1.6, s), fill=255)
        d.ellipse(ell(11.8, 13.0, 1.3, 1.6, s), fill=255)
        d.ellipse(ell(9.6, 17.2, 1.0, 1.3, s), fill=255)  # usta – jęk

    c.part("stitch", eyes, bevel=0.4, flat=0.4, bias=-0.3)
    return c


def slots() -> "T.Canvas":
    cx, cy = 10.0, 11.4
    c = T.Canvas()

    def gear(d, s):
        teeth = 8
        pts = []
        for k in range(teeth):
            a0 = k * 2 * np.pi / teeth - np.pi / 2
            for r, da in ((6.8, -0.36), (9.4, -0.20), (9.4, 0.20), (6.8, 0.36)):
                pts.append((cx + r * np.cos(a0 + da), cy + r * np.sin(a0 + da)))
        d.polygon(poly(pts, s), fill=255)
        d.ellipse(ell(cx, cy, 3.2, 3.2, s), fill=0)

    c.part("iron", gear, bevel=1.4, gloss=0.4, bias=0.18)

    def hub(d, s):
        d.ellipse(ell(cx, cy, 2.0, 2.0, s), fill=255)

    c.part("bone", hub, bevel=1.0, gloss=0.5, bias=-0.05)

    def rust(d, s):  # zaschnięta krew na dolnych zębach
        d.arc(ell(cx, cy, 7.6, 7.6, s), 40, 110, fill=255, width=int(1.8 * s * K))
        d.ellipse(ell(cx + 1.2, 20.6, 0.9, 1.1, s), fill=255)

    c.part("blood", rust, bevel=0.8, gloss=0.3, bias=-0.12)
    return c


# ------------------------------------------------------------------ v4: renderer płaski (3 tokeny + obrys)
FLAT_RAMPS = {
    "blood": ["scab", "blood", "bone-shade"],
    "soul": ["grace-dark", "grace", "bone-shade"],
    "gear": ["panel", "ash-light", "flesh-dark"],
    "hole": ["void", "void", "void"],
    "shine": ["bone-shade", "bone-shade", "bone-shade"],
}


def flat(parts: list) -> Image.Image:
    """parts: [(materiał, rysuj(d, s), faza w px siatki, próg światła, próg cienia)], ostatnia na wierzchu.
    Walor z bryły (mapa odległości → normalna, światło z lewej-góry) bez szumu: > light → światło, < shade → cień."""
    from PIL import ImageDraw
    from scipy import ndimage
    LW, LH, SS = T.LW, T.LH, T.SS
    W, H = LW * SS, LH * SS
    L = np.array([-0.6, -0.8])
    owner = np.full((H, W), -1, np.int32)
    val = np.zeros((H, W), np.float32)
    for i, (mat, fn, bevel, _lt, _sh) in enumerate(parts):
        m = Image.new("L", (W, H), 0)
        fn(ImageDraw.Draw(m), SS)
        m = np.asarray(m) > 127
        d = ndimage.distance_transform_edt(m).astype(np.float32)
        h = np.clip(d / (bevel * SS), 0, 1)
        h = 1.0 - (1.0 - h) ** 2
        gy, gx = np.gradient(ndimage.gaussian_filter(h, SS * 0.6))
        g = np.stack([gx, gy], -1)
        n = np.linalg.norm(g, axis=-1)
        facing = -(g @ L) / np.maximum(n, 1e-6)  # +1: ścianka zwrócona do światła
        v = np.where(n > 1e-4, facing * np.clip(n * SS * bevel * 1.5, 0, 1), 0.0)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        v = v + 0.35 * (1.0 - (xx / W + yy / H))  - 0.35  # cała bryła: lewa-góra jaśniej
        val = np.where(m, v, val)
        owner = np.where(m, i, owner)
    ow = owner.reshape(LH, SS, LW, SS).transpose(0, 2, 1, 3).reshape(LH, LW, -1)
    vv = val.reshape(LH, SS, LW, SS).transpose(0, 2, 1, 3).reshape(LH, LW, -1)
    img = Image.new("RGBA", (LW, LH), (0, 0, 0, 0))
    px = img.load()
    solid = np.zeros((LH, LW), bool)
    for y in range(LH):
        for x in range(LW):
            o = ow[y, x]
            vals, cnt = np.unique(o, return_counts=True)
            k = int(np.argmax(np.where(vals >= 0, cnt, -1)))
            if vals[k] < 0 or (o >= 0).sum() < o.size * 0.45:
                continue
            mat, _fn, _b, lt, sh = parts[vals[k]]
            v = float(vv[y, x][o == vals[k]].mean())
            ramp = FLAT_RAMPS[mat]
            tok = ramp[2] if v > lt else (ramp[0] if v < sh else ramp[1])
            px[x, y] = T.rgb(tok) + (255,)
            solid[y, x] = True
    ring = ndimage.binary_dilation(solid, np.ones((3, 3), bool)) & ~solid
    for y, x in zip(*np.nonzero(ring)):
        px[int(x), int(y)] = T.rgb("void") + (255,)
    return img


def blood_v4() -> Image.Image:
    def drop(d, s):
        d.polygon(poly([(10.0, 1.6), (12.6, 6.4), (15.8, 11.2), (4.2, 11.2), (7.4, 6.4)], s), fill=255)
        d.ellipse(ell(10.0, 14.6, 6.8, 6.6, s), fill=255)

    def shine(d, s):
        d.ellipse(ell(7.2, 13.0, 1.0, 2.0, s), fill=255)

    return flat([("blood", drop, 2.2, 0.9, -0.42), ("shine", shine, 0.5, 9.0, -99.0)])


def soul_v4() -> Image.Image:
    def wisp(d, s):
        d.ellipse(ell(9.6, 14.6, 6.4, 6.2, s), fill=255)
        d.polygon(poly([(3.4, 14.0), (5.0, 8.2), (8.4, 5.0), (10.0, 1.0), (11.2, 4.6), (14.4, 3.2), (13.6, 7.4),
                        (16.0, 11.0), (15.8, 14.0)], s), fill=255)
        d.polygon(poly([(4.6, 18.0), (3.0, 21.0), (7.4, 19.6)], s), fill=255)

    def face(d, s):
        d.ellipse(ell(7.4, 13.0, 1.3, 1.6, s), fill=255)
        d.ellipse(ell(11.8, 13.0, 1.3, 1.6, s), fill=255)
        d.ellipse(ell(9.6, 17.2, 1.0, 1.3, s), fill=255)

    return flat([("soul", wisp, 2.2, 0.75, -0.42), ("hole", face, 0.5, 9.0, -99.0)])


def slots_v4() -> Image.Image:
    cx, cy = 10.0, 11.4

    def gear(d, s):
        teeth = 8
        pts = []
        for k in range(teeth):
            a0 = k * 2 * np.pi / teeth - np.pi / 2 + np.pi / 8
            for r, da in ((7.4, -0.30), (10.0, -0.20), (10.0, 0.20), (7.4, 0.30)):
                pts.append((cx + r * np.cos(a0 + da), cy + r * np.sin(a0 + da)))
        d.polygon(poly(pts, s), fill=255)
        d.ellipse(ell(cx, cy, 3.5, 3.5, s), fill=0)  # otwór: przezroczysty (tło okienka), obrys `void` dookoła

    return flat([("gear", gear, 1.8, 0.62, -0.50)])


ICONS_V4 = {"blood": blood_v4, "soul": soul_v4, "slots": slots_v4}
ICONS = {"blood": blood, "soul": soul, "slots": slots}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    made = []
    for name, fn in ICONS_V4.items():
        im = fn()
        im.save(OUT / f"cur-{name}.png")
        made.append(im)
    k = 4
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    pv = Image.new("RGBA", (len(made) * (T.LW * k + 16) + 16, T.LH * k + 32), T.rgb("void-2") + (255,))
    for i, im in enumerate(made):
        pv.alpha_composite(im.resize((T.LW * k, T.LH * k), Image.NEAREST), (16 + i * (T.LW * k + 16), 16))
    pv.save(PREVIEW)
    print("ok:", ", ".join(ICONS_V4))


if __name__ == "__main__":
    main()
