#!/usr/bin/env python3
"""Znaki w polach na pieczątkę na drukach (29.12.2026, ROBOCZE): bryły z signs.js przerysowane tuszem jak nadruk.

    THREE_DIR=<…>/node_modules/three node ../char_glyphs/render.mjs /tmp/raw paper_signs
    python3 pack.py refuse                  # sam X odmowy (bez renderu)
    python3 pack.py decline                 # X odmowy w kresce monety: kontur i pełny tusz (bez renderu)
    python3 pack.py yield                   # sama biała flaga: godzę się na stratę (bez renderu)
    python3 pack.py /tmp/raw [katalog]      # domyślnie assets/ui/form/form_sign_<znak>.png, 400×280 (znak 200×140, ×2)

Plik to sam odcisk: biel z kryciem (alfa). Kolor tuszu nadaje gra (`Pal`, PaperSignField). Części: 1 papier (tylko kontur), 2 papier z kreskowanym cieniem, 3 i 4 pełny tusz, 5 papier w tuszu.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]
W, H, S, OUT_K = 200, 140, 8, 2
LINE = 1.15  # połowa kreski konturu (px znaku)
KINDS = {"all_or_nothing": 11, "take": 13}
LIGHT = np.array([-0.45, 0.62, 0.64])


def noise(rng, cell):
    g = rng.random((int(H * S / cell) + 3, int(W * S / cell) + 3)).astype("float32")
    im = Image.fromarray(g).resize((int(g.shape[1] * cell), int(g.shape[0] * cell)), Image.BICUBIC)
    return np.asarray(im)[:H * S, :W * S]


def rendered(raw, kind):
    idp = np.asarray(Image.open(raw / f"{kind}_id_000.png").convert("RGBA")).astype(int)
    return idp, np.asarray(Image.open(raw / f"{kind}_nrm_000.png").convert("RGB"), float) / 127.5 - 1


def decline():
    """X odmowy na Zakładzie: te same pociągnięcia co `cross`, w kresce monety – kontur, prześwit i pełny tusz w środku;
    na skrzyżowaniu jedno pociągnięcie leży na drugim."""
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    t = np.linspace(0, 1, 140)
    for i, (a, b, bend) in enumerate((((56, 24), (146, 117), 5), ((147, 22), (54, 118), -6))):
        a, b = np.array(a, float), np.array(b, float)
        n = np.array([a[1] - b[1], b[0] - a[0]]) / np.hypot(*(b - a))
        for grow, col in ((0.0, (1 + i, 100 + 40 * i, 0, 255)), (-3.0, (3 + i, 100 + 40 * i, 0, 255))):
            for u in t if grow == 0 else t[5:-9]:
                x, y = a + (b - a) * u + n * bend * np.sin(np.pi * u)
                r = max(0.4, 12.0 * min(1.0, 0.45 + 3.0 * u) * (1.0 - 0.72 * u ** 2.4) + grow)
                d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=col)
    return np.asarray(im).astype(int), np.broadcast_to([0.0, 0.62, 0.78], (H * S, W * S, 3))


def cross():
    """X odmowy (ZAKŁAD DIABŁA): dwa pociągnięcia grubym pędzlem, jeden pełny tusz (część 4) – bez bryły."""
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    t = np.linspace(0, 1, 90)
    for a, b, bend in (((56, 25), (146, 117), 5), ((147, 22), (54, 119), -6)):
        a, b = np.array(a, float), np.array(b, float)
        n = np.array([a[1] - b[1], b[0] - a[0]]) / np.hypot(*(b - a))
        for u in t:
            x, y = a + (b - a) * u + n * bend * np.sin(np.pi * u)
            r = 9.5 * min(1.0, 0.62 + 3.2 * u) * (1.0 - 0.55 * u ** 3)  # docisk na początku, uniesienie na końcu
            d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=(4, 128, 0, 255))
    return np.asarray(im).astype(int), np.zeros((H * S, W * S, 3))


def flag():
    """Biała flaga (zły event: godzę się na stratę): drzewce pełnym tuszem (4), płat jako papier z cieniem fałd (2)."""
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    u = np.linspace(0, 1, 120)
    wave = 7 * np.sin(u * 2 * np.pi * 1.15 + 0.4) * (0.35 + 0.65 * u)
    x = 68 + 84 * u
    top = np.stack([x, 24 + wave + 5 * u], 1)
    low = np.stack([x - 3 * u, 80 + wave - 1 * u], 1)
    tatter = np.array([[148, 73], [141, 66], [150, 59], [143, 50], [153, 43]], float)  # wystrzępiony brzeg
    pts = np.concatenate([top, tatter[::-1], low[::-1]])
    d.polygon([tuple(p) for p in pts * S], fill=(2, 128, 0, 255))
    for t in np.linspace(0, 1, 160):  # drzewce lekko pochylone
        px, py, r = 70 - 12 * t, 17 + 106 * t, 3.6 - 0.8 * t
        d.ellipse([(px - r) * S, (py - r) * S, (px + r) * S, (py + r) * S], fill=(4, 140, 0, 255))
    d.ellipse([(70 - 6.5) * S, 8 * S, (70 + 6.5) * S, 21 * S], fill=(4, 140, 0, 255))
    slope = np.gradient(wave, x)
    xx = np.arange(W * S) / S
    nx = np.interp(xx, x, slope) * 2.4
    n = np.stack([nx, np.full_like(nx, 0.1), np.ones_like(nx)], 1)
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    return np.asarray(im).astype(int), np.broadcast_to(n, (H * S, W * S, 3))


def sign(idp, nrm, seed):
    rng = np.random.default_rng(seed)
    idp = idp.copy()
    idp[[0, -1]] = idp[:, [0, -1]] = 0  # brzeg płótna pusty – `roll` zawija
    on = idp[..., 3] > 127
    part, depth = np.where(on, idp[..., 0], 0), np.where(on, idp[..., 1], 0)
    edge = np.zeros_like(on)
    for ax in (0, 1):
        for d in (1, -1):
            p2, z2 = np.roll(part, d, ax), np.roll(depth, d, ax)
            edge |= (part != p2) | (on & np.roll(on, d, ax) & (abs(depth - z2) > 3))
    solid = np.isin(part, (3, 4))
    # kontur: grubość faluje jak przy docisku
    dist = nd.distance_transform_edt(~edge) / S
    line = dist < LINE * (0.72 + 0.62 * noise(rng, 90))
    # światło między pełnym tuszem a pełnym tuszem (nakładające się czarne części)
    gap = nd.binary_dilation(edge & solid & nd.binary_erosion(on, iterations=int(1.6 * S)), iterations=int(0.55 * S))
    # cień: równe kreski pod kątem, tylko po ciemnej stronie bryły
    lum = (nrm * LIGHT).sum(-1)
    yy, xx = np.mgrid[0:H * S, 0:W * S] / S
    wave = (xx * 0.62 + yy + 0.7 * noise(rng, 70)) % 4.2 / 4.2
    want = np.clip((0.60 - lum) * 0.95, 0, 0.62)
    hatch = (part == 2) & (wave < want) & (want > 0.12)
    ink = ((line & ~(part == 5)) | solid | hatch)
    ink[gap & solid] = False
    # strzępki brzegu i tusz, który nie wszędzie chwycił papier
    soft = nd.gaussian_filter(ink.astype(float), 0.32 * S)
    soft += (noise(rng, 7) - 0.5) * 0.5 + (noise(rng, 26) - 0.5) * 0.22
    cov = np.clip((soft - 0.46) * 7, 0, 1)
    wear = 0.86 + 0.14 * np.clip((noise(rng, 60) - 0.2) * 3, 0, 1)
    specks = np.clip((noise(rng, 5) * 0.62 + noise(rng, 38) * 0.38 - 0.80) * 16, 0, 1)
    cov *= wear * (1 - 0.85 * specks)
    a = Image.fromarray((cov * 255).astype("uint8")).resize((W * OUT_K, H * OUT_K), Image.BOX)
    out = Image.new("RGBA", a.size, (255, 255, 255, 0))
    out.putalpha(a)
    return out


def save(im, name, dst):
    dst.mkdir(parents=True, exist_ok=True)
    im.save(dst / f"form_sign_{name}.png", optimize=True)
    print(name, im.getbbox())


if __name__ == "__main__":
    src = Path(sys.argv[1])
    out_dir = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "assets/ui/form"
    drawn = {"refuse": (cross, 17), "yield": (flag, 19), "decline": (decline, 23)}  # znaki bez renderu
    for kind, (make, seed) in drawn.items():
        if str(src) == kind or str(src) not in drawn:
            save(sign(*make(), seed), kind, out_dir)
    if str(src) not in drawn:
        for kind, s in KINDS.items():
            save(sign(*rendered(src, kind), s), kind, out_dir)
