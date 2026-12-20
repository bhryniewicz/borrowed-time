#!/usr/bin/env python3
"""Symbol WILD automatu („Pieczęć Wszystkiego”, 20.12.2026) – PLACEHOLDER do czasu wersji z ComfyUI.

Wild zastępuje każdy symbol linii. Bez napisu „WILD”: znak z naszego świata, z tej samej rodziny co symbole bębnów
(assets/ui/reels/sym_*.png: ok. 84 px, obrys void-deep ok. 3 px, światło z lewej-góry, ziarniste cieniowanie,
ściśle tokeny palety, alfa 0/255 – jak pal_quant).

Rysunek proceduralny w 8× (gładkie kształty, oświetlenie z pola wysokości), zmniejszenie BOX do 84 px,
kwantyzacja `nearest` do tokenów materiału, obrys `void-deep`.

Koncepcje (arkusz porównawczy – `--sheet <png>`):
  A1  Pieczęć Wszystkiego – bordowy lak, kość: pierścień glifów + gwiazda ośmiu dróg z okiem; ułamana krawędź,
      ściekający lak (WYBRANA)
  A2  to samo w czarnym laku
  B   Oko w okuciu – żelazna moneta-oko z nitami, pionowa źrenica
  C   Znamię – romb kości z wypalonym znakiem (rogi + klepsydra), żarzące się brzegi oparzenia
Wyjście gry (wariant A1):
  assets/ui/reels/sym_wild.png        – symbol (spoczynek, statyczny)
  assets/ui/reels/sym_wild_core.png   – pieczęć bez znaku środka (tło przemiany: w zagłębieniu pojawia się symbol)
  assets/ui/reels/sym_wild_sigil.png  – sam znak środka (core + sigil = sym_wild piksel w piksel)
  assets/ui/reels/sym_wild_glyphs.png – pierścień glifów (maska `bone`, kod barwi go żarem / pulsem spoczynku)
Użycie: python3 art/v3/gen_reel_wild.py [--sheet out.png]
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pal_quant import nearest, rgb  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/reels"
N = 84          # płótno symbolu (px gry)
S = 8           # nadpróbkowanie
H = N * S
C = N / 2.0     # środek
LIGHT = np.array([-0.62, -0.72, 0.9])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
OUTLINE = 2.6   # obrys void-deep (px gry)
TILE = Path(__import__("os").environ.get("WILD_TILE", "/nonexistent"))  # płytka bębna do arkusza (zrzut gry)

RAMP = {
    "wax": ["scab-deep", "scab-dark", "scab", "blood", "alarm"],
    "wax_black": ["void-deep", "iron-shadow", "void-2", "panel", "ash-light"],
    "bone": ["flesh-dark", "flesh", "bone-shade", "bone"],
    "iron": ["iron-shadow", "void-2", "panel", "ash-light", "flesh-dark"],
    "iris": ["scab-dark", "scab", "blood", "alarm"],
    "burn": ["void-deep", "scab-deep", "scab-dark"],
}
TOKENS_ALL = ["void-deep", "void", "iron-shadow", "void-2", "panel", "ash-light", "scab-deep", "scab-dark", "scab",
              "blood", "alarm", "flesh-dark", "flesh", "bone-shade", "bone"]


# --- rysowanie w 8× ---

def canvas() -> Image.Image:
    return Image.new("L", (H, H), 0)


def P(x: float, y: float) -> tuple:
    return (x * S, y * S)


def poly(pts: list, im: Image.Image | None = None, fill: int = 255) -> Image.Image:
    im = im or canvas()
    ImageDraw.Draw(im).polygon([P(x, y) for x, y in pts], fill=fill)
    return im


def ellipse(cx: float, cy: float, rx: float, ry: float, im: Image.Image | None = None, fill: int = 255) -> Image.Image:
    im = im or canvas()
    ImageDraw.Draw(im).ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=fill)
    return im


def m(im: Image.Image) -> np.ndarray:
    return np.asarray(im, np.float32) / 255.0


def blob(cx: float, cy: float, r: float, wob: list, seed: int, n: int = 180) -> list:
    rng = np.random.default_rng(seed)
    ph = rng.uniform(0, math.tau, len(wob))
    pts = []
    for i in range(n):
        t = math.tau * i / n
        rr = r + sum(a * math.sin(k * t + p) for (k, a), p in zip(wob, ph))
        pts.append((cx + rr * math.cos(t), cy + rr * math.sin(t)))
    return pts


def ring(cx: float, cy: float, r0: float, r1: float) -> np.ndarray:
    return np.clip(m(ellipse(cx, cy, r1, r1)) - m(ellipse(cx, cy, r0, r0)), 0, 1)


def star(cx: float, cy: float, ro: float, ri: float, n: int = 8, rot: float = -math.pi / 2) -> list:
    pts = []
    for i in range(2 * n):
        r = ro if i % 2 == 0 else ri
        t = rot + math.pi * i / n
        pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    return pts


# --- cieniowanie ---

def shade(mask: np.ndarray, soft: float = 2.2, base: float = 0.45, k: float = 0.75, dome: float = 0.0,
          seed: int = 0, grain: float = 0.10) -> np.ndarray:
    """Walor 0..1 kształtu: oświetlenie z lewej-góry z pola wysokości (rozmyta maska) + kopuła + ziarno (na siatce
    pikseli gry – ziarniste cieniowanie jak u pozostałych symboli)."""
    h = ndimage.gaussian_filter(mask, soft * S)
    if dome:
        d = ndimage.distance_transform_edt(mask > 0.5) / S
        h = h + dome * np.sqrt(np.clip(d, 0, 40) / 40.0)
    gy, gx = np.gradient(h * 22.0)
    nrm = np.dstack([-gx, -gy, np.ones_like(h)])
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    lam = np.clip(nrm @ LIGHT, 0, 1)
    rng = np.random.default_rng(seed)
    # ziarno w plamach 2 px (jak mozaika pozostałych symboli), z drobnym szumem 1 px
    g2 = rng.normal(0, 1, (N // 2, N // 2)).repeat(2 * S, 0).repeat(2 * S, 1)
    g1 = rng.normal(0, 1, (N, N)).repeat(S, 0).repeat(S, 1)
    g = 0.75 * g2 + 0.45 * g1
    return np.clip(base + k * (lam - 0.55) + grain * g, 0, 1)


def paint(acc: np.ndarray, mask: np.ndarray, val: np.ndarray, ramp: str) -> None:
    names = RAMP[ramp]
    pal = np.stack([rgb(n) for n in names]) / 255.0
    idx = np.minimum((val * len(names)).astype(int), len(names) - 1)
    col = pal[idx]
    a = mask[..., None]
    acc[..., :3] = col * a + acc[..., :3] * (1 - a)
    acc[..., 3] = mask + acc[..., 3] * (1 - mask)


def flat(acc: np.ndarray, mask: np.ndarray, token: str) -> None:
    a = mask[..., None]
    acc[..., :3] = (rgb(token) / 255.0) * a + acc[..., :3] * (1 - a)
    acc[..., 3] = mask + acc[..., 3] * (1 - mask)


def down(acc: np.ndarray, tokens: list | None = None) -> Image.Image:
    """8× → 84 px (BOX na premultiplied alfie), kwantyzacja do tokenów, alfa 0/255."""
    pm = acc.copy()
    pm[..., :3] *= pm[..., 3:4]
    ch = [np.asarray(Image.fromarray(np.ascontiguousarray(pm[..., c]), "F").resize((N, N), Image.BOX))
          for c in range(4)]
    p = np.dstack(ch)
    al = np.clip(p[..., 3], 0, 1)
    rgbv = np.where(al[..., None] > 1e-4, p[..., :3] / np.maximum(al[..., None], 1e-4), 0)
    im = Image.fromarray(np.clip(np.dstack([rgbv * 255, al * 255]) + 0.5, 0, 255).astype(np.uint8), "RGBA")
    return nearest(im, tokens or TOKENS_ALL)


def outline(im: Image.Image, r: float = OUTLINE) -> Image.Image:
    a = np.asarray(im)
    al = a[..., 3] > 0
    yy, xx = np.mgrid[-3:4, -3:4]
    st = (xx ** 2 + yy ** 2) <= r * r
    grown = ndimage.binary_dilation(al, st)
    out = np.zeros_like(a)
    out[grown] = np.append(rgb("void-deep"), 255).astype(np.uint8)
    out[al] = a[al]
    return Image.fromarray(out, "RGBA")


def new_acc() -> np.ndarray:
    return np.zeros((H, H, 4), np.float32)


# --- A: Pieczęć Wszystkiego ---

GLYPH_R0 = 19.8   # wewnętrzna krawędź pasa glifów
GLYPH_R1 = 28.6   # zewnętrzna
DISH_R = 19.0     # zagłębienie odcisku (tu pojawia się symbol przy przemianie)


def glyph_ring_mask(cx: float, cy: float) -> np.ndarray:
    """Pas glifów między dwoma pierścieniami kości: osiem znaków, po jednym na każdy symbol bębna (kropla, dusza,
    czaszka, klucz, korona, klepsydra, pieczęć, Ocalony) – na tej skali czytelne jako „napis w nieznanym piśmie”."""
    g = ring(cx, cy, GLYPH_R0, GLYPH_R0 + 1.3) + ring(cx, cy, GLYPH_R1 - 1.3, GLYPH_R1)
    im = canvas()
    d = ImageDraw.Draw(im)
    rm = (GLYPH_R0 + GLYPH_R1) / 2.0
    for i in range(8):
        t = -math.pi / 2 + math.tau * i / 8 + math.pi / 8
        x, y = cx + rm * math.cos(t), cy + rm * math.sin(t)
        k = i
        P = _P13(x, y)
        if k == 0:    # kropla
            d.polygon([P(x, y - 2.4), P(x + 1.7, y + 0.6), P(x - 1.7, y + 0.6)], fill=255)
            d.ellipse([P(x - 1.7, y - 0.8), P(x + 1.7, y + 2.2)], fill=255)
        elif k == 1:  # dusza – oczko
            d.ellipse([P(x - 1.9, y - 1.9), P(x + 1.9, y + 1.9)], fill=255)
            d.ellipse([P(x - 0.7, y - 0.7), P(x + 0.7, y + 0.7)], fill=0)
        elif k == 2:  # czaszka – kropki oczu pod łukiem
            d.rectangle([P(x - 1.9, y - 1.9), P(x + 1.9, y + 0.6)], fill=255)
            d.rectangle([P(x - 1.0, y + 0.6), P(x + 1.0, y + 2.0)], fill=255)
        elif k == 3:  # klucz
            d.ellipse([P(x - 1.6, y - 2.4), P(x + 1.6, y + 0.4)], fill=255)
            d.rectangle([P(x - 0.5, y), P(x + 0.5, y + 2.6)], fill=255)
        elif k == 4:  # korona
            d.polygon([P(x - 2.2, y + 1.6), P(x - 2.2, y - 1.8), P(x - 1.0, y - 0.4), P(x, y - 2.2),
                       P(x + 1.0, y - 0.4), P(x + 2.2, y - 1.8), P(x + 2.2, y + 1.6)], fill=255)
        elif k == 5:  # klepsydra
            d.polygon([P(x - 1.9, y - 2.2), P(x + 1.9, y - 2.2), P(x - 1.9, y + 2.2), P(x + 1.9, y + 2.2)],
                      fill=255)
        elif k == 6:  # pieczęć – krzyż
            d.rectangle([P(x - 0.6, y - 2.3), P(x + 0.6, y + 2.3)], fill=255)
            d.rectangle([P(x - 2.0, y - 0.6), P(x + 2.0, y + 0.6)], fill=255)
        else:         # Ocalony – ramiona w górę
            d.polygon([P(x - 2.2, y - 2.2), P(x, y + 0.4), P(x + 2.2, y - 2.2), P(x + 0.7, y + 2.3),
                       P(x - 0.7, y + 2.3)], fill=255)
    return np.clip(g + m(im), 0, 1)


def _P13(x0: float, y0: float):
    """P() z glifem powiększonym 1,3× wokół (x0, y0)."""
    return lambda x, y: ((x0 + (x - x0) * 1.3) * S, (y0 + (y - y0) * 1.3) * S)


def sigil_mask(cx: float, cy: float) -> np.ndarray:
    """Gwiazda ośmiu dróg (wszystkie kierunki = wszystkie symbole); w środku oko (rysowane osobno)."""
    return m(poly(star(cx, cy, 16.6, 5.8)))


def wax_shape(cx: float, cy: float, seed: int) -> np.ndarray:
    body = m(poly(blob(cx, cy, 33.6, [(5, 0.9), (9, 0.55), (15, 0.3)], seed)))
    drips = canvas()
    d = ImageDraw.Draw(drips)
    for x0, x1, yb, r in ((-12.5, -5.5, 39.0, 2.7), (7.5, 12.5, 35.5, 2.1), (-22.5, -18.0, 31.5, 1.7)):
        d.polygon([P(cx + x0, cy + 24), P(cx + x1, cy + 25), P(cx + (x0 + x1) / 2 + r * 0.7, cy + yb),
                   P(cx + (x0 + x1) / 2 - r * 0.7, cy + yb)], fill=255)
        d.ellipse([P(cx + (x0 + x1) / 2 - r, cy + yb - r), P(cx + (x0 + x1) / 2 + r, cy + yb + r)], fill=255)
    # ułamany klin w prawym górnym rogu (ostre krawędzie)
    chip = m(poly([(cx + 17, cy - 36), (cx + 40, cy - 30), (cx + 38, cy - 9), (cx + 27.5, cy - 15), (cx + 24, cy - 24)]))
    return np.clip(np.clip(body + m(drips), 0, 1) - chip, 0, 1)


def seal_a(black: bool = False, with_sigil: bool = True, seed: int = 7) -> np.ndarray:
    cx, cy = C, C - 3.0
    acc = new_acc()
    wax = "wax_black" if black else "wax"
    wax_m = wax_shape(cx, cy, seed)
    paint(acc, wax_m, shade(wax_m, soft=2.8, base=0.33, k=0.95, dome=0.3, seed=seed), wax)
    # przełam: jaśniejsza ścianka laku wzdłuż ułamanej krawędzi
    edge = np.clip(m(poly([(cx + 24, cy - 24), (cx + 27.5, cy - 15), (cx + 38, cy - 9), (cx + 36, cy - 7.4),
                          (cx + 26, cy - 12.6), (cx + 22.4, cy - 22.6)])) * wax_m, 0, 1)
    flat(acc, edge, "blood" if not black else "panel")
    # odcisk: zagłębienie (ciemniejsze, światło od dołu-prawej) w środku
    dish = m(ellipse(cx, cy, DISH_R, DISH_R))
    paint(acc, dish, np.clip(1.0 - shade(dish, soft=1.0, base=0.62, k=1.2, seed=seed + 1, grain=0.06), 0, 1) * 0.5,
          wax)
    # pęknięcie od ułamania w głąb laku
    crack = m(poly([(cx + 26.5, cy - 14.5), (cx + 20, cy - 9.5), (cx + 17, cy - 10.5), (cx + 20.5, cy - 8.3),
                    (cx + 27.2, cy - 13.4)]))
    flat(acc, crack, "scab-deep" if not black else "void-deep")
    gr = glyph_ring_mask(cx, cy)
    paint(acc, gr, shade(gr, soft=0.5, base=0.62, k=1.0, seed=seed + 2, grain=0.05), "bone")
    if with_sigil:
        sg = sigil_mask(cx, cy)
        paint(acc, sg, shade(sg, soft=1.0, base=0.6, k=1.2, seed=seed + 3, grain=0.05), "bone")
        eye = m(poly([(cx - 6.6, cy), (cx - 3, cy - 3.4), (cx + 3, cy - 3.4), (cx + 6.6, cy), (cx + 3, cy + 3.4),
                      (cx - 3, cy + 3.4)]))
        flat(acc, eye, "void-deep")
        iris = m(ellipse(cx, cy, 3.0, 3.0))
        paint(acc, iris, shade(iris, soft=0.4, base=0.6, k=0.8, seed=seed + 4, grain=0.0), "iris")
        flat(acc, m(ellipse(cx, cy, 0.8, 2.8)), "void-deep")
    # blik laku (lewa góra)
    flat(acc, m(ellipse(cx - 21, cy - 20.5, 3.6, 1.9)) * wax_m, "ash-light" if black else "alarm")
    flat(acc, m(ellipse(cx - 22, cy - 21.2, 1.3, 0.9)) * wax_m, "bone")
    return acc


# --- B: Oko w okuciu ---

def eye_b(seed: int = 11) -> np.ndarray:
    cx, cy = C, C
    acc = new_acc()
    bez = m(ellipse(cx, cy, 31.5, 31.5))
    spikes = m(poly([(cx, cy - 38), (cx + 5, cy - 29), (cx - 5, cy - 29)]))
    for ang in (90, 180, 270):
        im = Image.fromarray((spikes * 255).astype(np.uint8)).rotate(-ang, center=(cx * S, cy * S),
                                                                    resample=Image.BILINEAR)
        spikes = np.maximum(spikes, m(im))
    iron_m = np.clip(bez + spikes, 0, 1)
    paint(acc, iron_m, shade(iron_m, soft=2.0, base=0.5, k=1.0, dome=0.4, seed=seed), "iron")
    inner = m(ellipse(cx, cy, 24.0, 24.0))
    flat(acc, inner, "void-deep")
    for i in range(8):
        t = math.tau * i / 8 + math.pi / 8
        rv = m(ellipse(cx + 27.8 * math.cos(t), cy + 27.8 * math.sin(t), 1.8, 1.8))
        paint(acc, rv, shade(rv, soft=0.3, base=0.62, k=1.0, seed=seed + i, grain=0.0), "bone")
    sclera = m(poly([(cx - 21, cy + 1), (cx - 11, cy - 11), (cx, cy - 13.5), (cx + 11, cy - 11), (cx + 21, cy + 1),
                     (cx + 11, cy + 10.5), (cx, cy + 12.5), (cx - 11, cy + 10.5)]))
    paint(acc, sclera, shade(sclera, soft=2.0, base=0.55, k=0.9, dome=0.3, seed=seed + 20, grain=0.07), "bone")
    rng = np.random.default_rng(seed)
    im = canvas()
    d = ImageDraw.Draw(im)
    for _ in range(7):
        a0 = rng.uniform(0, math.tau)
        x0, y0 = cx + 19 * math.cos(a0), cy + 9 * math.sin(a0)
        x1, y1 = cx + 12 * math.cos(a0 + rng.uniform(-.3, .3)), cy + 7 * math.sin(a0)
        d.line([P(x0, y0), P(x1, y1)], fill=255, width=int(0.7 * S))
    flat(acc, m(im) * sclera, "blood")
    iris = m(ellipse(cx, cy, 9.0, 9.0)) * sclera
    paint(acc, iris, shade(iris, soft=1.0, base=0.6, k=1.0, dome=0.4, seed=seed + 30), "iris")
    flat(acc, m(ellipse(cx, cy, 2.2, 8.0)), "void-deep")
    flat(acc, m(ellipse(cx - 3.4, cy - 3.6, 1.4, 1.4)), "bone")
    lid = m(poly([(cx - 21, cy + 1), (cx - 11, cy - 11), (cx, cy - 13.5), (cx + 11, cy - 11), (cx + 21, cy + 1),
                  (cx + 11, cy - 8.5), (cx, cy - 10.5), (cx - 11, cy - 8.5)]))
    flat(acc, lid, "flesh-dark")
    return acc


# --- C: Znamię w kości ---

def brand_c(seed: int = 23) -> np.ndarray:
    cx, cy = C, C
    acc = new_acc()
    plate = m(poly([(cx, cy - 35), (cx + 33, cy - 1), (cx + 1, cy + 35), (cx - 34, cy + 1)]))
    chips = m(poly([(cx + 22, cy - 13), (cx + 29, cy - 6), (cx + 21, cy - 6)]))
    plate = np.clip(plate - chips, 0, 1)
    paint(acc, plate, shade(plate, soft=2.4, base=0.6, k=0.9, dome=0.3, seed=seed, grain=0.09), "bone")
    im = canvas()
    d = ImageDraw.Draw(im)
    d.line([P(cx - 22, cy - 2), P(cx - 13, cy + 4), P(cx - 15, cy + 9)], fill=255, width=int(0.8 * S))
    d.line([P(cx + 10, cy + 17), P(cx + 16, cy + 12)], fill=255, width=int(0.8 * S))
    flat(acc, m(im) * plate, "flesh-dark")
    # oparzenie: rogi + klepsydra
    burn = m(poly([(cx - 8, cy - 9), (cx + 8, cy - 9), (cx, cy + 1)]))
    burn = np.maximum(burn, m(poly([(cx, cy + 1), (cx + 8, cy + 11), (cx - 8, cy + 11)])))
    horns = m(poly([(cx - 8, cy - 9), (cx - 15, cy - 21), (cx - 11, cy - 10)]))
    horns = np.maximum(horns, m(poly([(cx + 8, cy - 9), (cx + 15, cy - 21), (cx + 11, cy - 10)])))
    burn = np.clip(burn + horns, 0, 1)
    glow = np.clip(ndimage.gaussian_filter(burn, 1.6 * S) * 2.2, 0, 1) * plate
    flat(acc, (glow > 0.25).astype(np.float32) * plate, "alarm")
    flat(acc, (glow > 0.5).astype(np.float32) * plate, "blood")
    paint(acc, burn, shade(burn, soft=0.8, base=0.3, k=0.6, seed=seed + 2, grain=0.12), "burn")
    return acc


# --- arkusz i eksport ---

def sym(acc: np.ndarray, tokens: list | None = None) -> Image.Image:
    return outline(down(acc, tokens))


def export_game() -> dict:
    OUT.mkdir(parents=True, exist_ok=True)
    full = sym(seal_a())
    core = sym(seal_a(with_sigil=False))
    fa, ca = np.asarray(full), np.asarray(core)
    diff = np.any(fa != ca, axis=-1)
    sig = np.zeros_like(fa)
    sig[diff] = fa[diff]
    sig[..., 3] = np.where(diff & (fa[..., 3] > 0), 255, 0)
    sig[sig[..., 3] == 0] = 0
    gr = down(_rgba_mask(glyph_ring_mask(C, C - 3.0)), ["bone"])
    out = {"wild": full, "wild_core": core, "wild_sigil": Image.fromarray(sig, "RGBA"), "wild_glyphs": gr}
    for k, im in out.items():
        im.save(OUT / f"sym_{k}.png")
        print(k, im.size)
    return out


def _rgba_mask(mk: np.ndarray) -> np.ndarray:
    acc = new_acc()
    flat(acc, mk, "bone")
    return acc


def sheet(path: Path) -> None:
    """Arkusz: obecne symbole + koncepcje w skali gry (na płytce bębna) i w powiększeniu ×4."""
    cur = ["blood", "soul", "skull", "key", "crown", "hourglass", "seal", "survivor"]
    concepts = [("A1 PIECZEC WSZYSTKIEGO (bordo) - WYBRANA", sym(seal_a())), ("A2 PIECZEC (czarny lak)", sym(seal_a(True))),
                ("B OKO W OKUCIU", sym(eye_b())), ("C ZNAMIE W KOSCI", sym(brand_c()))]
    tile = Image.open(TILE).convert("RGBA") if (
        TILE).exists() else None
    cw = 104
    W = max(len(cur), len(concepts)) * cw + 40
    im = Image.new("RGBA", (W + 4 * 0, 120 + 130 + 4 * 92 + 80), tuple(rgb("void-2").astype(int)) + (255,))
    d = ImageDraw.Draw(im)

    def cell(x: int, y: int) -> None:
        if tile is not None:
            im.alpha_composite(tile.resize((96, 96)), (x, y))
        else:
            d.rectangle([x, y, x + 95, y + 95], fill=tuple(rgb("panel").astype(int)))

    d.text((20, 6), "OBECNE SYMBOLE (skala gry)", fill=tuple(rgb("bone").astype(int)))
    for i, s in enumerate(cur):
        x, y = 20 + i * cw, 22
        cell(x, y)
        t = Image.open(OUT / f"sym_{s}.png").convert("RGBA")
        im.alpha_composite(t, (x + 48 - t.width // 2, y + 48 - t.height // 2))
    d.text((20, 128), "KONCEPCJE WILD (skala gry, na plytce)", fill=tuple(rgb("bone").astype(int)))
    for i, (lab, t) in enumerate(concepts):
        x, y = 20 + i * cw, 144
        cell(x, y)
        im.alpha_composite(t, (x + 48 - t.width // 2, y + 48 - t.height // 2))
    y0 = 256
    d.text((20, y0), "POWIEKSZENIE x4", fill=tuple(rgb("bone").astype(int)))
    for i, (lab, t) in enumerate(concepts):
        big = t.resize((t.width * 4, t.height * 4), Image.NEAREST)
        x = 20 + (i % 2) * 360
        y = y0 + 16 + (i // 2) * 360
        if im.height < y + 350:
            im2 = Image.new("RGBA", (im.width, y + 360), tuple(rgb("void-2").astype(int)) + (255,))
            im2.alpha_composite(im)
            im = im2
            d = ImageDraw.Draw(im)
        im.alpha_composite(big, (x, y))
        d.text((x, y + 338), lab, fill=tuple(rgb("bone-shade").astype(int)))
    im.save(path)
    print("sheet", path, im.size)


if __name__ == "__main__":
    if "--sheet" in sys.argv:
        sheet(Path(sys.argv[sys.argv.index("--sheet") + 1]))
    else:
        export_game()
