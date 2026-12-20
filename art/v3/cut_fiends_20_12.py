#!/usr/bin/env python3
"""Cięcie nowych postaci od autora (20.12.2026): Sukkub (ofiara) + 4 demony → styl i paleta ofiar v4.

Użycie:  python3 art/v3/cut_fiends_20_12.py [--preview DIR] [--only id …]

Źródła (art/v3/src/demony_20_12/):
  succubus_sheet_src.png – rząd ofiar + SUCCUBUS po prawej (piksel logiczny ≈ 3 px); wycinamy tylko sukkuba
  fiends4_src.png        – 4 demony na czarnym tle (piksel logiczny ≈ 6 px): imp, skrzydlaty, osiłek, demonica

Kroki (wzór: art/v3/cut_victims_19_12.py):
 1. Siatka pikseli logicznych (widmo gradientu), kolor komórki = mediana środka.
 2. Tło → alfa: zalewanie od brzegu po komórkach ciemnych i nienasyconych (tło ≈ 9,8,10); linia ziemi odcięta ramką.
 3. KOLOR – wspólna paleta ofiar `art/v3/victim_palette.json` (wyciągnięta z assets/sprites/v3/cellar/victim_*.png;
    tworzona tylko, gdy jej nie ma – plik wspólny z innymi skryptami):
    a) najpierw tonalnie do ofiar: neutralne (skóra, szare ciało, błony) – krzywa L*: cienie bez zmian, światła
       podniesione prawie do poziomu ofiar (LIGHTS; sukkub z arkusza ofiar – bez krzywej), barwa a*/b* obrócona
       o HUE_TURN w stronę skóry ofiar (mniej fioletu);
       czerwienie/bordo/magenty (odcień −75…25°, nasycenie > 0,38) – mediany odcienia, nasycenia, jasności
       przesunięte na mediany czerwieni ofiar (Lichwiarz, Kowal, Zegarmistrz, Heretyk, Niewinna; demony −39° → −19°,
       jasność 0,18 → 0,27): czysta czerwień krwi zamiast fioletowego bordo, bez `alarm`;
    b) potem kwantyzacja do palety ofiar (Lab; czerwienie tylko do barw „red”, reszta do „neutral”/„skin”).
    Brzeg sylwetki: ciemne skrajne komórki → `void-2` (jak ofiary paczki „nowy styl”, cv.outline).
 4. Skala: sukkub w skali piksela ofiar (ten sam arkusz: Ksiądz 244 px źródła → 185 px sprite'a ≈ 0,75/px);
    demony jedną wspólną skalą FIEND_SCALE – wysokości zróżnicowane wg źródła (imp mały, osiłek i demonica wyraźnie
    więksi od ofiar). Logiczny obraz ×12 Nearest → LANCZOS (premultiplied) = zmiękczenie jak ofiary v4.
    Płótno = sylwetka + margines, stopy na wierszu H−5 (jak FOOT_Y=211 przy 216), środek poziomo = środek nóg.
 5. Sukkub: poświata `_glow_1/_2` jak u Szczególnych (cv.glow).
"""
from __future__ import annotations

import argparse
import glob
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cut_victims_19_12 as cv  # noqa: E402  (siatka, czyszczenie maski, brzeg, poświata, Lab)

ROOT = cv.ROOT
SRC = ROOT / "art/v3/src/demony_20_12"
OUT = ROOT / "assets/sprites/v3/cellar"
PALETTE = ROOT / "art/v3/victim_palette.json"
VICTIM_SCALE = 0.75     # px sprite'a na px arkusza ofiar (Ksiądz 244 → 185, Medium 240 → 177)
FIEND_SCALE = 0.5       # px sprite'a na px arkusza demonów
FOOT_PAD = 4            # wierszy pod stopami (jak ofiary: 216 − 212)
RED_REF = ("victim_usurer", "victim_smith", "victim_clockmaker", "victim_heretic", "victim_innocent")

# id: plik, ramka (x0, y0, x1, y1) w px źródła – dół tuż nad linią ziemi, zakres okresu siatki, skala
CFG = {
    "victim_succubus": {"src": "succubus_sheet_src.png", "box": (1495, 296, 1752, 583), "per": (2.6, 3.8),
                        "scale": VICTIM_SCALE, "glow": True, "tone": False},
    "fiend_whelp":   {"src": "fiends4_src.png", "box": (62, 560, 322, 822), "per": (5.0, 7.5), "scale": FIEND_SCALE},
    "fiend_stalker": {"src": "fiends4_src.png", "box": (392, 366, 772, 822), "per": (5.0, 7.5), "scale": FIEND_SCALE},
    "fiend_brute":   {"src": "fiends4_src.png", "box": (796, 282, 1268, 822), "per": (5.0, 7.5), "scale": FIEND_SCALE},
    "fiend_matron":  {"src": "fiends4_src.png", "box": (1306, 244, 1684, 822), "per": (5.0, 7.5), "scale": FIEND_SCALE},
}


# ---------------------------------------------------------------- kolor: przestrzenie
def _lab_inv(lab: np.ndarray) -> np.ndarray:
    L, a, b = lab[..., 0], lab[..., 1], lab[..., 2]
    fy = (L + 16.0) / 116.0
    f = np.stack([fy + a / 500.0, fy, fy - b / 200.0], -1)
    xyz = np.where(f > 0.206893, f ** 3, (f - 16.0 / 116.0) / 7.787) * np.array([0.9505, 1.0, 1.089], np.float32)
    m = np.array([[3.2406, -1.5372, -0.4986], [-0.9689, 1.8758, 0.0415], [0.0557, -0.2040, 1.0570]], np.float32)
    c = xyz @ m.T
    c = np.where(c > 0.0031308, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - 0.055, 12.92 * c)
    return np.clip(c * 255.0, 0, 255)


def _hsv(c: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    p = c / 255.0
    mx, mn = p.max(-1), p.min(-1)
    d = mx - mn + 1e-9
    r, g, b = p[..., 0], p[..., 1], p[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60.0
    h = (h + 180.0) % 360.0 - 180.0  # −180…180, czerwień wokół 0, magenta < 0
    return h, d / np.maximum(mx, 1e-9), mx


def _rgb_from_hsv(h: np.ndarray, s: np.ndarray, v: np.ndarray) -> np.ndarray:
    hh = (h % 360.0) / 60.0
    i = np.floor(hh).astype(int) % 6
    f = hh - np.floor(hh)
    p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    sel = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]
    out = np.zeros(h.shape + (3,), np.float32)
    for k, (r, g, b) in enumerate(sel):
        m = i == k
        out[m] = np.stack([r[m], g[m], b[m]], -1)
    return out * 255.0


def is_red(c: np.ndarray) -> np.ndarray:
    h, s, v = _hsv(c)
    return (h > -75) & (h < 25) & (s > 0.38) & (v > 0.07)


# ---------------------------------------------------------------- wzorzec z ofiar
def _victim_pixels() -> dict[str, np.ndarray]:
    out = {}
    for f in sorted(glob.glob(str(OUT / "victim_*.png"))):
        n = Path(f).stem
        if "glow" in n or n == "victim_succubus":
            continue
        a = np.asarray(Image.open(f).convert("RGBA")).astype(np.float32)
        out[n] = a[a[..., 3] > 250][:, :3]
    return out


def _kmeans(x: np.ndarray, k: int, seed: int = 7) -> np.ndarray:
    rs = np.random.default_rng(seed)
    cen = x[rs.choice(len(x), k, replace=False)]
    for _ in range(40):
        lab = ((x[:, None] - cen[None]) ** 2).sum(-1).argmin(1)
        new = np.stack([x[lab == j].mean(0) if (lab == j).any() else cen[j] for j in range(k)])
        if np.allclose(new, cen, atol=1e-3):
            break
        cen = new
    return cen


def make_palette() -> None:
    """Wspólna paleta ofiar: k-średnie w Lab osobno dla neutralnych (18) i czerwieni (8) ze wszystkich victim_*.png.
    Tworzy plik tylko, jeśli go nie ma (współdzielony)."""
    if PALETTE.exists():
        return
    px = _victim_pixels()
    allp = np.concatenate(list(px.values()))
    red = is_red(allp)
    cols = []
    for role, sel, k in (("neutral", ~red, 18), ("red", red, 8)):
        lab = cv._lab(allp[sel][:: max(1, sel.sum() // 60000)])
        cen = _kmeans(lab, k)
        for c in sorted(cen, key=lambda v: v[0]):
            rgb = np.round(_lab_inv(c)).astype(int)
            cols.append({"hex": "#%02x%02x%02x" % tuple(rgb), "role": role})
    if PALETTE.exists():  # drugi skrypt mógł go zapisać w międzyczasie
        return
    PALETTE.write_text(json.dumps({
        "note": "Wspólna paleta ofiar v4 – k-średnie (Lab) z assets/sprites/v3/cellar/victim_*.png (bez poświat): "
                "18 neutralnych (cienie, szarości ubrań, skóra, kość) + 8 czerwieni. Nowe postacie (ofiary, demony) "
                "kwantyzuje się do niej przed zmiękczeniem. Utworzona przez art/v3/cut_fiends_20_12.py (20.12.2026).",
        "colors": cols}, ensure_ascii=False, indent=1) + "\n")


def load_palette() -> tuple[np.ndarray, np.ndarray]:
    d = json.loads(PALETTE.read_text())
    cols = d["colors"] if isinstance(d, dict) else d
    rgb, isred = [], []
    for c in cols:
        h = (c["hex"] if isinstance(c, dict) else c).lstrip("#")
        rgb.append([int(h[i:i + 2], 16) for i in (0, 2, 4)])
        role = (c.get("role") or c.get("group") or "") if isinstance(c, dict) else ""
        isred.append(role == "red" if role else False)
    rgb = np.array(rgb, np.float32)
    isred = np.array(isred) if any(isred) else is_red(rgb)
    return rgb, isred


def victim_stats() -> dict:
    px = _victim_pixels()
    neu = np.concatenate([p[~is_red(p)] for p in px.values()])
    red = np.concatenate([p[is_red(p)] for n, p in px.items() if n in RED_REF])
    lab = cv._lab(neu)
    bins = np.linspace(0, 100, 21)
    idx = np.clip(np.digitize(lab[:, 0], bins) - 1, 0, 19)
    ab = np.full((20, 2), np.nan, np.float32)
    for k in range(20):
        m = idx == k
        if m.sum() > 30:
            ab[k] = lab[m, 1:].mean(0)
    known = np.nonzero(~np.isnan(ab[:, 0]))[0]
    for k in range(20):
        if np.isnan(ab[k, 0]):
            ab[k] = ab[known[np.abs(known - k).argmin()]]
    h, s, v = _hsv(red)
    return {"L": np.sort(lab[:, 0]), "ab": ab, "bins": bins, "rh": np.sort(h), "rs": np.sort(s), "rv": np.sort(v)}


def _qmap(x: np.ndarray, ref_sorted: np.ndarray) -> np.ndarray:
    """Dopasowanie kwantylami: ranga x we własnym rozkładzie → wartość o tej randze w ref."""
    if x.size == 0:
        return x
    r = (np.argsort(np.argsort(x, kind="stable"), kind="stable") + 0.5) / x.size
    return np.quantile(ref_sorted, r)


# krzywa tonalna (L*): cienie zostają, światła podniesione do poziomu ofiar (p97 neutralnych ofiar ≈ 48, p99,5 ≈ 56);
# demony nieco poniżej (LIGHTS), żeby zostały „ciemniejszymi” istotami
LIGHTS = (41.0, 49.0)   # cel dla p97 i p99,5 neutralnych pikseli postaci
MID_LIFT = 1.12         # mediana lekko w górę
HUE_TURN = 15.0         # ° obrotu a*/b* neutralnych w stronę skóry ofiar (demony: −12…−27° → skóra ofiar −9…30°)
RED_SPREAD = 0.8        # rozrzut jasności czerwieni wokół mediany ofiar


def tone_curve(L: np.ndarray) -> np.ndarray:
    p5, p50, p97, p995 = np.percentile(L, [5, 50, 97, 99.5])
    xs = [0.0, p5, p50, p97, p995, max(100.0, p995 + 1)]
    ys = [0.0, p5, p50 * MID_LIFT, max(LIGHTS[0], p97), max(LIGHTS[1], p995), 100.0]
    xs = np.maximum.accumulate(np.array(xs) + np.arange(len(xs)) * 1e-3)
    return np.interp(L, xs, ys)


def recolor(c: np.ndarray, fg: np.ndarray, st: dict, pal: tuple[np.ndarray, np.ndarray], tone: bool = True) -> np.ndarray:
    out = c.copy()
    red = is_red(c) & fg
    neu = fg & ~red
    lab = cv._lab(c[neu])
    L = tone_curve(lab[:, 0]) if tone else lab[:, 0]
    # własna barwa postaci, obrócona o HUE_TURN w stronę ciepłej skóry ofiar (mniej fioletu)
    t = np.radians(HUE_TURN if tone else 0.0)
    a, b = lab[:, 1], lab[:, 2]
    ab = np.stack([a * np.cos(t) - b * np.sin(t), a * np.sin(t) + b * np.cos(t)], -1)
    out[neu] = _lab_inv(np.concatenate([L[:, None], ab], -1))
    # czerwienie: mediany odcienia/nasycenia/jasności → mediany czerwieni ofiar, rozrzut jasności RED_SPREAD
    # (gładko, bez rozciągania szumu); potem i tak tylko barwy „red” palety ofiar
    h, s_, v = _hsv(c[red])
    if h.size:
        h2 = h + (np.median(st["rh"]) - np.median(h))
        s2 = np.clip(s_ + (np.median(st["rs"]) - np.median(s_)), 0, 1)
        v2 = np.clip(np.median(st["rv"]) + (v - np.median(v)) * RED_SPREAD, 0, np.quantile(st["rv"], 0.99))
        out[red] = _rgb_from_hsv(h2, s2, v2)
    # kwantyzacja do wspólnej palety ofiar
    prgb, pred = pal
    plab = cv._lab(prgb)
    for m, sel in ((neu, ~pred), (red, pred)):
        if m.any():
            d = ((cv._lab(out[m])[:, None] - plab[sel][None]) ** 2).sum(-1)
            out[m] = prgb[sel][d.argmin(1)]
    return out


# ---------------------------------------------------------------- siatka i maska
def logical(a: np.ndarray, lo: float, hi: float) -> tuple[np.ndarray, float, float]:
    gx = np.abs(np.diff(a, axis=1)).sum(axis=(0, 2))
    gy = np.abs(np.diff(a, axis=0)).sum(axis=(1, 2))
    bx, by = cv._bounds(gx, *cv._period(gx, lo, hi)), cv._bounds(gy, *cv._period(gy, lo, hi))
    h, w = len(by) - 1, len(bx) - 1
    out = np.zeros((h, w, 3), np.float32)
    for j in range(h):
        y0, y1 = by[j], by[j + 1]
        my = max(1, (y1 - y0) // 4)
        for i in range(w):
            x0, x1 = bx[i], bx[i + 1]
            mx = max(1, (x1 - x0) // 4)
            cell = a[min(y0 + my, y1 - 1):max(y1 - my, y0 + my + 1), min(x0 + mx, x1 - 1):max(x1 - mx, x0 + mx + 1)]
            out[j, i] = np.median(cell.reshape(-1, 3), axis=0)
    return out, a.shape[1] / w, a.shape[0] / h


def mask(c: np.ndarray) -> np.ndarray:
    lum = c.mean(-1)
    sat = c.max(-1) - c.min(-1)
    bg = (lum <= 14.5) & (sat < 7)
    fg = ~cv._flood(bg)
    # zamknięte wyspy tła (pętla ogona, między skrzydłem a ciałem): kolor tła (nie ciemniejszy obrys), ≥ 3 komórki
    isl = bg & (lum >= 7.0) & fg
    lab, n = ndimage.label(isl)
    for k in range(1, n + 1):
        m = lab == k
        if m.sum() >= 3:
            fg &= ~m
    return cv.clean(fg)


# ---------------------------------------------------------------- skala i płótno
def place(rgb: np.ndarray, fg: np.ndarray, cell: tuple[float, float], scale: float) -> Image.Image:
    h, w = fg.shape
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    rgba[..., 3] = fg * 255
    k = 12
    big = Image.fromarray(rgba, "RGBA").resize((w * k, h * k), Image.NEAREST)
    tw, th = round(w * cell[0] * scale), round(h * cell[1] * scale)
    pm = np.asarray(big).astype(np.float32)
    pm[..., :3] *= pm[..., 3:4] / 255.0
    chans = [Image.fromarray(pm[..., i]).resize((tw, th), Image.LANCZOS) for i in range(4)]
    arr = np.stack([np.asarray(ch) for ch in chans], -1)
    a = np.clip(arr[..., 3], 0, 255)
    rgbo = np.where(a[..., None] > 0.5, arr[..., :3] * 255.0 / np.maximum(a[..., None], 1e-3), 0)
    small = np.dstack([np.clip(rgbo, 0, 255), a]).astype(np.uint8)
    small[small[..., 3] < 8] = 0
    im = Image.fromarray(small, "RGBA")
    al = np.asarray(im)[..., 3] > 128
    bb = im.getchannel("A").getbbox()
    rows = np.nonzero(al.any(1))[0]
    legs = al[rows.max() - (rows.max() - rows.min()) // 5:rows.max() + 1]
    cx = np.nonzero(legs)[1].mean()  # środek nóg = punkt zaczepienia (skrzydła/ogon nie przesuwają postaci)
    half = max(cx - bb[0], bb[2] - cx) + 8
    cw = int(math.ceil(2 * half / 8) * 8)
    ch = int(math.ceil((bb[3] - bb[1] + FOOT_PAD + 8) / 8) * 8)
    out = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    out.alpha_composite(im, (round(cw / 2 - cx), ch - FOOT_PAD - bb[3]))
    return out


def build(name: str, st: dict, pal: tuple[np.ndarray, np.ndarray], prev: Path | None) -> Image.Image:
    cfg = CFG[name]
    src = np.asarray(Image.open(SRC / cfg["src"]).convert("RGB")).astype(np.float32)
    x0, y0, x1, y1 = cfg["box"]
    c, cw, chh = logical(src[y0:y1, x0:x1], *cfg["per"])
    fg = mask(c)
    q = recolor(c, fg, st, pal, cfg.get("tone", True))
    q, fg = cv.outline(q, fg)
    sprite = place(q, fg, (cw, chh), cfg["scale"])
    sprite.save(OUT / f"{name}.png")
    if cfg.get("glow"):
        for f in (1, 2):
            cv.glow(sprite, f).save(OUT / f"{name}_glow_{f}.png")
    print(f"{name}: logical {c.shape[1]}×{c.shape[0]} (cell {cw:.2f}×{chh:.2f}), canvas {sprite.size}, "
          f"bbox {sprite.getchannel('A').getbbox()}")
    if prev:
        prev.mkdir(parents=True, exist_ok=True)
        for tag, col in (("src", c), ("out", q)):
            rgba = np.zeros(c.shape[:2] + (4,), np.uint8)
            rgba[..., :3] = np.clip(col, 0, 255).astype(np.uint8)
            rgba[..., 3] = fg * 255
            bg = Image.new("RGBA", rgba.shape[1::-1], (60, 140, 60, 255))
            bg.alpha_composite(Image.fromarray(rgba, "RGBA"))
            bg.resize((rgba.shape[1] * 4, rgba.shape[0] * 4), Image.NEAREST).save(prev / f"{name}_logical_{tag}.png")
    return sprite


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=Path)
    ap.add_argument("--only", nargs="*")
    args = ap.parse_args()
    make_palette()
    pal = load_palette()
    st = victim_stats()
    for n in CFG:
        if not args.only or n in args.only:
            build(n, st, pal, args.preview)
