"""Krew, Dusze i Złom w dokładności ikon perków (autor 22.12.2026: „mniej pikselowo, dokładnie narysowane”).
Drobny piksel: ikona licznika ma 44×48 komórek (1 komórka = 1 px ekranu, dawniej 22×24 ×2). Każdy materiał ma własną
rampę 4–6 tokenów palety, światło z lewej-góry, obrys `void`, alfa 0/255.
  Krew, Dusze – bryły liczone z kształtu (wypukłość → normalna → ton rampy); Złom – kowadło
  z młotem (motyw perka Warsztat mistrza) z płaszczyzn w tonach stali i czerwieni.
Warianty: `A` – wierny ikonom perków, `B` – prostszy (mniej tonów, bez fałd, strzępów i odprysków).
Użycie (z katalogu repo):
  python3 art/v3/gen_resource_icons_v3.py <katalog>     # <katalog>/A i <katalog>/B
  python3 art/v3/gen_resource_icons_v3.py --install A   # do gry + wpisy manifestu; potem `godot --headless --import`"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

from gen_resource_icons import CELLAR, CLEAR, CUR, GREY, RES, TOK, VOID, remap, rgb, strike

H = 8  # podpróbek na komórkę
LIGHT = np.array([-0.52, -0.62, 0.59])
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47
RAMP = {
    "blood": {"A": ("scab-dark", "scab", "blood", "alarm"), "B": ("scab", "blood", "alarm")},
    "soul": {"A": ("wall-seam", "panel", "grace-dark", "grace"), "B": ("panel", "grace-dark", "grace")},
}
# progi światła (rosnąco) między tonami rampy
CUTS = {
    "blood": {"A": (0.13, 0.42, 0.90), "B": (0.36, 0.90)},
    "soul": {"A": (0.10, 0.36, 0.87), "B": (0.28, 0.88)},
}


def poly(size: tuple, pts: list) -> np.ndarray:
    im = Image.new("1", (size[0] * H, size[1] * H))
    ImageDraw.Draw(im).polygon([(x * H, y * H) for x, y in pts], fill=1)
    return np.asarray(im).copy()


def grid(size: tuple) -> tuple:
    y, x = np.mgrid[0:size[1] * H, 0:size[0] * H]
    return (x + 0.5) / H, (y + 0.5) / H


def ellipse(x: np.ndarray, y: np.ndarray, cx: float, cy: float, rx: float, ry: float, deg: float = 0.0) -> np.ndarray:
    t = np.radians(deg)
    u, v = (x - cx) * np.cos(t) + (y - cy) * np.sin(t), -(x - cx) * np.sin(t) + (y - cy) * np.cos(t)
    return (u / rx) ** 2 + (v / ry) ** 2 <= 1


def relief(mask: np.ndarray, radius: float) -> np.ndarray:
    """Wypukłość kształtu (komórki): zaokrąglona krawędź o promieniu `radius`."""
    d = np.clip(nd.distance_transform_edt(mask) / H, 0, radius)
    return np.sqrt(np.clip(radius ** 2 - (radius - d) ** 2, 0, None))


def lit(height: np.ndarray, soft: float) -> np.ndarray:
    z = nd.gaussian_filter(height, soft * H)
    gy, gx = np.gradient(z, 1 / H)
    n = np.stack([-gx, -gy, np.ones_like(z)])
    return np.clip((n * LIGHT[:, None, None]).sum(0) / np.sqrt((n ** 2).sum(0)), 0, 1)


def cells(a: np.ndarray) -> np.ndarray:
    h, w = a.shape[0] // H, a.shape[1] // H
    return a.reshape(h, H, w, H).mean((1, 3))


def tone(light: np.ndarray, mat: str, var: str, dither: float) -> np.ndarray:
    b = np.tile(BAYER, (light.shape[0] // 4 + 1, light.shape[1] // 4 + 1))[:light.shape[0], :light.shape[1]]
    ramp = np.array([rgb(TOK[t]) for t in RAMP[mat][var]])
    return ramp[np.digitize(light + b * dither, CUTS[mat][var])]


def compose(rgb_cells: np.ndarray, alpha: np.ndarray) -> Image.Image:
    """Komórki + obrys 1 komórka `void`."""
    a = np.pad(alpha, 1)
    c = np.pad(rgb_cells, ((1, 1), (1, 1), (0, 0)))
    edge = nd.binary_dilation(a) & ~a
    c[edge] = VOID
    im = Image.fromarray(np.dstack([c, (a | edge) * 255]).astype(np.uint8), "RGBA")
    im.putdata([p if p[3] else CLEAR for p in im.get_flattened_data()])
    return im.crop(im.getbbox())


def blood(h: int, var: str) -> Image.Image:
    """Kropla: ciemny brzeg, odbicie u dołu z prawej, połysk po stronie światła."""
    w = round(h * 0.70)
    size = (w, h)
    x, y = grid(size)
    r = w / 2 - 0.2
    cy = h - r - 0.2
    t = np.clip((cy - y) / cy, 0, 1)
    half = np.where(y >= cy, np.sqrt(np.clip(r * r - (y - cy) ** 2, 0, None)), r * (1 - t ** 1.55) ** 1.12)
    m = np.abs(x - w / 2) <= half
    li = lit(np.sqrt(np.clip(half ** 2 - (x - w / 2) ** 2, 0, None)), 0.6)  # bryła obrotowa
    li = np.where(ellipse(x, y, w * 0.62, cy + r * 0.42, r * 0.62, r * 0.34, -35) & (li < 0.42), li + 0.16, li)
    al = cells(m) > 0.5
    c = tone(cells(li), "blood", var, 0.05 if var == "A" else 0.0)
    shine = cells(ellipse(x, y, w * 0.30, cy - r * 0.12, r * 0.13, r * 0.36, 18)) > 0.5
    c[shine] = rgb(TOK["bone" if var == "A" else "bone-shade"])
    if var == "A":
        soft = nd.binary_dilation(shine) & ~shine
        c[soft & al] = rgb(TOK["alarm"])
        c[cells(ellipse(x, y, w * 0.37, cy + r * 0.42, r * 0.09, r * 0.09)) > 0.4] = rgb(TOK["bone-shade"])
    return compose(c, al)


SOUL = [(9, 14), (8, 21), (5, 26), (2.2, 33), (2, 40), (4.6, 37.5), (6, 40), (8.4, 34), (10, 36), (10.6, 42), (12.6, 45.5),
        (14.4, 40), (16, 38), (17.6, 43), (19.4, 47), (21.4, 41), (23, 38.5), (25, 42), (26.8, 46), (28.4, 40), (30, 38),
        (32, 43), (34.2, 45), (35, 38), (36, 34), (38.4, 39), (40, 36.5), (42, 38), (41.6, 32), (39, 26), (36, 21), (35, 14)]


def soul(h: int, var: str) -> Image.Image:
    """Zjawa: puste oczodoły, rozdarte usta, płachta w strzępach."""
    k = h / 47.0
    size = (round(44 * k), h)
    x, y = grid(size)
    m = poly(size, [(a * k, b * k) for a, b in SOUL]) | ellipse(x, y, 22 * k, 15 * k, 13.6 * k, 13.8 * k)
    eyes = ellipse(x, y, 15.4 * k, 15.2 * k, 4.0 * k, 5.3 * k, 16) | ellipse(x, y, 28.6 * k, 15.2 * k, 4.0 * k, 5.3 * k, -16)
    jag = [(15.5, 26), (17.5, 24), (19.5, 26.6), (22, 23.6), (24.5, 26.6), (26.5, 24), (28.5, 26), (29, 31), (27, 36),
           (25.4, 33.4), (23.4, 37), (21, 33.8), (18.8, 36), (15.4, 31)]
    plain = [(16, 27), (19, 24.6), (25, 24.6), (28, 27), (28, 32), (25, 35.5), (19, 35.5), (16, 32)]
    mouth = poly(size, [(a * k, b * k) for a, b in (jag if var == "A" else plain)])
    hole = eyes | mouth
    z = relief(m, 11 * k)
    if var == "A":  # fałdy płachty schodzące w strzępy
        z = z + 0.9 * k * np.sin(x / k * 0.95 + 0.6) * np.clip((y / k - 25) / 12, 0, 1)
    z = z - 3.0 * k * nd.gaussian_filter(hole.astype(float), 1.1 * k * H)  # zapadnięte oczodoły i usta
    li = lit(z, 0.55) - 0.10 * np.clip((y / k - 26) / 20, 0, 1)
    al = cells(m) > 0.5
    c = tone(cells(li), "soul", var, 0.07 if var == "A" else 0.0)
    dark = cells(hole) > 0.5
    c[dark] = rgb(TOK["void-deep"])
    if var == "A" and h > 36:  # głębia: cieplejszy brzeg cienia u dołu oczodołów
        rim = dark & ~nd.binary_erosion(dark, iterations=1) & (np.arange(h)[:, None] > 15 * k)
        c[rim] = VOID
    return compose(c, al)


# Kowadło z młotem w układzie 42×43 komórki, od tyłu do przodu: (ton, obrys pod spodem, tylko A, punkty)
SCRAP = [
    # trzonek
    ("blood", 1, 0, [(19, 10), (39, 0.6), (41, 3.4), (21, 13.6)]),
    ("alarm", 0, 0, [(19, 10), (39, 0.6), (39.7, 1.6), (19.6, 11.2)]),
    ("scab", 0, 1, [(20.6, 12.8), (40.6, 2.7), (41, 3.4), (21, 13.6)]),
    # stopa i trzon
    ("panel", 1, 0, [(8, 36), (13, 33.4), (31, 33.4), (37, 36.4), (37, 41.4), (28, 41.4), (25.6, 39.6), (21, 39.6),
                     (18.6, 42.4), (8, 41.4)]),
    ("flesh", 0, 0, [(8, 36), (13, 33.4), (17.4, 33.6), (19, 36.6), (18.6, 37.8)]),
    ("bone-shade", 0, 1, [(8, 36), (13, 33.4), (15, 33.5), (10.6, 36.4)]),
    ("ash-light", 0, 0, [(8, 36.2), (18.6, 37.8), (18.6, 42.4), (8, 41.4)]),
    ("ash-light", 0, 0, [(28, 34), (31, 33.4), (37, 36.4), (36.6, 37.6), (29, 36.8)]),
    ("ash-light", 0, 0, [(15, 24), (34, 24), (30, 28), (29, 32), (31.4, 35.6), (14.6, 35.6), (17.4, 32), (17, 28)]),
    ("flesh-dark", 0, 0, [(15, 24), (19, 24), (20.2, 28), (20, 32), (17.6, 35.4), (14.6, 35.6), (17.4, 32), (17, 28)]),
    ("panel", 0, 0, [(27, 24), (34, 24), (30, 28), (29, 32), (31.4, 35.6), (27.4, 35.6), (25.8, 32), (26, 28)]),
    ("wall-seam", 0, 1, [(14, 24), (35, 23), (32.6, 25.8), (16.2, 26)]),  # cień pod blatem
    # róg
    ("flesh-dark", 1, 0, [(0, 21.6), (6, 19.4), (13, 18.4), (14, 25.4), (8, 25.8), (3, 23.8)]),
    ("bone-shade", 0, 0, [(0, 21.6), (6, 19.4), (13, 18.4), (13.4, 21), (6, 22)]),
    ("bone", 0, 1, [(1.6, 21), (6, 19.4), (12.6, 18.4), (12.6, 19.5), (6.4, 20.6)]),
    ("panel", 0, 0, [(3, 23.8), (13.8, 23.8), (14, 25.4), (8, 25.8)]),
    # blat: ściana przednia i wierzch
    ("ash-light", 1, 0, [(13, 19.6), (41.4, 17), (41.4, 20.8), (35, 23.6), (14, 25)]),
    ("flesh-dark", 0, 0, [(13, 19.6), (18, 19.2), (18, 24.6), (14, 25)]),
    ("panel", 0, 0, [(30, 21.4), (41.4, 19.6), (41.4, 20.8), (35, 23.6), (30, 24)]),
    ("bone-shade", 0, 0, [(13, 18.6), (18.6, 15.8), (41.4, 14.4), (41.4, 17.2), (36, 18.8), (14, 20.6)]),
    ("bone", 0, 0, [(13, 18.6), (18.6, 15.8), (41.4, 14.4), (41.4, 15.5), (19, 17), (14, 19.6)]),
    ("void", 0, 1, [(34.6, 15.9), (37.4, 15.7), (37.4, 17), (34.6, 17.2)]),  # otwór w blacie
    ("flesh", 0, 1, [(22, 18.9), (28.4, 18.3), (28.4, 19.4), (22, 20)]),
    # młot: obuch na ukos, trzy płaszczyzny
    ("ash-light", 1, 0, [(8.6, 5.8), (15.6, 3), (21.6, 14.4), (14.4, 17.4)]),
    ("flesh", 0, 0, [(8.6, 5.8), (11.4, 4.7), (17.2, 16.2), (14.4, 17.4)]),
    ("bone-shade", 0, 1, [(8.6, 5.8), (9.8, 5.3), (15.5, 16.9), (14.4, 17.4)]),
    ("bone", 0, 0, [(8.6, 5.8), (10.8, 2.8), (17, 0.6), (15.6, 3)]),
    ("panel", 0, 0, [(15.6, 3), (17, 0.6), (22.8, 11.8), (21.6, 14.4)]),
    ("wall-seam", 0, 1, [(13.6, 14.4), (20.4, 11.8), (21, 13), (14.2, 15.7)]),  # okucie obucha
    ("blood", 0, 0, [(9.4, 10.6), (11.2, 9.8), (12.6, 12.4), (10.9, 13.2)]),  # koniec trzonka
    ("alarm", 0, 1, [(20, 21), (21.2, 21), (21.2, 24.4), (20, 26.6)]),  # zaciek krwi z blatu
    ("blood", 0, 1, [(19, 19.4), (22.4, 19), (22.4, 21.6), (19, 22)]),
]
# tony wariantu B: rampa krótsza
PLAIN = {"flesh-dark": "ash-light", "wall-seam": "panel"}


def scrap(w: int, var: str) -> Image.Image:
    """Kowadło (róg, blat, trzon, stopa) z młotem – płaszczyzny jak w ikonie perka Warsztat mistrza."""
    k = w / 42.0
    size = (w, round(43 * k))
    names = ["", "void"]
    votes = np.zeros((size[1] * H, size[0] * H), int)
    for tok, line, only_a, pts in SCRAP:
        if only_a and (var == "B" or w < 30):
            continue
        tok = PLAIN.get(tok, tok) if var == "B" else tok
        if tok not in names:
            names.append(tok)
        m = poly(size, [(x * k, y * k) for x, y in pts])
        if line:  # cienka linia `void` między bryłami
            ring_ = nd.binary_dilation(m, iterations=round(0.8 * H)) & ~m
            votes[ring_ & (votes > 0)] = 1
        votes[m] = names.index(tok)
    part = np.stack([cells(votes == i) for i in range(len(names))])
    al = part[0] < 0.5
    part[0] = 0
    ramp = np.array([(0, 0, 0)] + [rgb(TOK[n]) for n in names[1:]])
    return compose(ramp[part.argmax(0)], al)


# plik w grze: (rysunek, płótno w komórkach, wymiar rysunku bez obrysu, piksel pliku, `_none`)
FILES = {
    CUR + "cur-blood.png": (blood, (44, 48), 44, 1, False),
    CUR + "cur-soul.png": (soul, (44, 48), 45, 1, False),
    CUR + "cur-slots.png": (scrap, (44, 48), 42, 1, False),
    CELLAR + "icon_blood.png": (blood, (32, 40), 38, 2, False),
    CELLAR + "icon_soul.png": (soul, (32, 32), 30, 2, False),
    CELLAR + "icon_scrap.png": (scrap, (36, 28), 25, 4, False),
    RES + "bloodNone.png": (blood, (32, 40), 38, 2, True),
    RES + "soulNone.png": (soul, (32, 32), 30, 2, True),
}


def make(f: str, var: str) -> Image.Image:
    fn, canvas, n, px, none = FILES[f]
    im = fn(n, var)
    assert im.width <= canvas[0] and im.height <= canvas[1], (f, im.size)
    cv = Image.new("RGBA", canvas, CLEAR)
    cv.paste(im, ((canvas[0] - im.width) // 2, (canvas[1] - im.height) // 2))
    if none:
        cv = strike(remap(cv, GREY | {"scab-dark": "wall-seam"}), 1)
    return cv.resize((canvas[0] * px, canvas[1] * px), Image.NEAREST)


def install(var: str) -> None:
    man = Path("data/assets.json")
    s = man.read_text()
    src = f"art/v3/gen_resource_icons_v3.py --install {var} (22.12.2026, dokładność ikon perków)"
    for f in FILES:
        make(f, var).save(f)
        a = s.index(f'"file": "{f}"')
        a, b = s.rindex("{", 0, a), s.index("\n    }", a)
        e = re.sub(r'"source": "[^"]*"', f'"source": "{src}"', s[a:b], count=1)
        if f.startswith(CUR):  # 1 komórka = 1 px ekranu; LINEAR tylko dla mniejszych kadrów (cena w Alembiku)
            e = re.sub(r'"size": \[\s*\d+,\s*\d+\s*\]', '"size": [\n        44,\n        48\n      ]', e)
            e = re.sub(r'"scale": \d+', '"scale": 1', e)
            e = re.sub(r"(pixel art 21 tokenów, alfa 0/255, )[^\"]*", r"\g<1>44×48 komórek, 1:1 na ekranie", e)
            if '"display_scale"' not in e:
                e += ',\n      "display_scale": 1.0,\n      "filter": "linear"'
        s = s[:a] + e + s[b:]
    man.write_text(s)


def main() -> None:
    if sys.argv[1] == "--install":
        install(sys.argv[2])
        return
    for var in "AB":
        d = Path(sys.argv[1]) / var
        d.mkdir(parents=True, exist_ok=True)
        for f in FILES:
            make(f, var).save(d / Path(f).name)


if __name__ == "__main__":
    main()
