#!/usr/bin/env python3
"""Wykończenie kryształów z three.js: światło liniowe (.f32) + ścianki (.ink) -> PNG z kreską tuszu i przezroczystym tłem.

Użycie: python3 finish_crystals.py <surowe> <wyjscie> [--stones=a,b] [--batches=6] [--frames=16]
Daje: <id>_512.png, <id>_512_cien.png (osobna warstwa cienia), <id>_128.png (kadr jak obecne ikony),
<id>_paleta_128.png (siatka 64x64 x2, tylko rampa kolorów) i <id>_petla_16x256.png / _16x128.png (taśmy).
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
VOID = np.array(TOK["void"]) / 255
# ekspozycja, kontrast, nasycenie, siła kresek na ściankach
LOOK = {"quartz": (1.75, 1.25, 1.1, .6), "garnet": (1.6, 1.28, 1.05, .45), "onyx": (1.0, 1.1, 1.05, .35),
        "opal": (1.0, 1.1, 1.15, 0.), "amethyst": (2.1, 1.12, 1.12, .5)}
# fiolety spoza 21 tokenów: PROPOZYCJA, przedłużenie fioletów z teł Maszyn (#3d2d3e, #4e374b)
VIOLET = [(42, 32, 56), (77, 51, 108), (122, 82, 166), (176, 140, 214)]
RAMP = {"quartz": ["panel", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone"],
        "garnet": ["scab-deep", "scab-dark", "scab", "blood", "alarm", "bone"],
        "onyx": ["void-deep", "void", "void-2", "panel", "ash-light", "scab", "flesh", "bone-shade", "bone"],
        "opal": ["ash-light", "flesh-dark", "flesh", "bone-shade", "bone", "alarm", "blood", "grace", "grace-dark"],
        "amethyst": ["void-deep", "panel", "ash-light", "flesh-dark", "bone-shade", "bone"] + VIOLET}


def blur(a, r):
    """Rozmycie Gaussa tablicy float (H, W[, C])."""
    return cv2.GaussianBlur(np.ascontiguousarray(a, dtype=np.float32), (0, 0), r)


def load(raw, name):
    side = round((((raw / f"{name}.ink").stat().st_size) / 4) ** .5)
    n = side // 2
    f = np.fromfile(raw / f"{name}.f32", np.float32).reshape(-1, n, n, 4)[:, ::-1, :, :3]
    ink = np.fromfile(raw / f"{name}.ink", np.uint8).reshape(side, side, 4)[::-1]
    return np.nan_to_num(f), ink


def beauty(f, look):
    """Średnia partii bez świetlików, potem ekspozycja, bloom, krzywa filmowa, kontrast."""
    exp, con, sat, _ = look
    med = np.median(f, 0)
    c = np.minimum(f, med * 2 + .15).mean(0) * exp
    # samotne świetliki: piksel dużo jaśniejszy od mediany sąsiedztwa
    lum = c.max(2)
    m = cv2.medianBlur(lum.astype(np.float32), 5)
    c *= np.minimum(1, (m * 1.8 + .04) / np.maximum(lum, 1e-6))[..., None]
    # lekkie odszumienie (w krzywej ekranu, żeby cienie nie zostały ziarniste)
    d = (np.clip(c / 4, 0, 1) ** .4 * 255).astype(np.uint8)
    c = (cv2.fastNlMeansDenoisingColored(np.ascontiguousarray(d), None, 3, 4, 5, 15) / 255.) ** 2.5 * 4 + np.maximum(c - 4, 0)
    k = c.shape[0] / 512
    hot = np.maximum(c - .9, 0)
    c = c + .16 * blur(hot, 5 * k) + .08 * blur(hot, 16 * k)
    c = c * (1 + c / 9) / (1 + c * .72)
    c = np.clip(c, 0, 1) ** (1 / 2.2)
    g = c.mean(2, keepdims=True)
    c = g + (c - g) * sat
    return np.clip(.42 + (c - .42) * con, 0, 1)


def edges(ink):
    a = ink.astype(np.int16)
    e = np.zeros(a.shape[:2], np.float32)
    for ax in (0, 1):
        d = np.abs(np.diff(a, axis=ax))
        hit = np.clip((np.maximum(d[..., :2].max(2) * 1.6, (d[..., 2] > 2) * 90.) - 14) / 60, 0, 1)
        hit = hit * (np.take(a, range(1, a.shape[ax]), ax)[..., 3] > 0) * (np.take(a, range(a.shape[ax] - 1), ax)[..., 3] > 0)
        s = [slice(None)] * 2
        s[ax] = slice(1, None)
        e[tuple(s)] = np.maximum(e[tuple(s)], hit)
    # drobinki (czubek kryształu przebijający skałę) bez kreski – inaczej robią się z nich zawijasy tuszu
    least = (ink.shape[0] / 2048) ** 2 * 1500
    for v in np.unique(ink[..., 2][ink[..., 3] > 0]):
        n, lab, st, _ = cv2.connectedComponentsWithStats((ink[..., 2] == v).astype(np.uint8), connectivity=8)
        small = np.flatnonzero(st[:, cv2.CC_STAT_AREA] < least)
        if len(small):
            e[grow(np.isin(lab, small).astype(np.float32), 2) > 0] = 0
    return e


def grow(m, r):
    """Pogrubienie maski o r pikseli (gładkie, okrągłe)."""
    r = round(r)
    return cv2.dilate(m.astype(np.float32), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1)))


def compose(f, ink, look, outline, line, box=None):
    """RGBA (premultiplied float) w rozdzielczości .ink. outline/line: grubości jako ułamek boku kadru."""
    n = ink.shape[0]
    c = beauty(f, look)
    c = np.dstack([np.asarray(Image.fromarray(c[..., i].astype(np.float32)).resize((n, n), Image.LANCZOS)) for i in range(3)])
    c = np.clip(c, 0, 1)
    mask = (ink[..., 3] > 0).astype(np.float32)
    side = box if box else n
    if look[3]:
        w = max(1, round(line * side / 2))
        e = blur(grow(edges(ink), w), .7)[..., None] * look[3]
        c = c * (1 - e) + VOID * .8 * e
    # ciemniejszy brzeg pod konturem – jak dociśnięte piórko
    inner = 1 - blur(1 - blur(mask, .5), side * .012)
    c = c * (.55 + .45 * np.clip(inner * 1.6 - .6, 0, 1))[..., None]
    a = np.clip(grow(mask, round(outline * side)), 0, 1)
    m = blur(mask, .6)[..., None]
    rgb = c * m + VOID * (1 - m)
    return np.dstack([rgb * a[..., None], a])


def bbox(ink):
    ys, xs = np.where(ink[..., 3] > 0)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def frame(p, box, size, fill):
    """Wycina kwadrat wokół box i zmniejsza tak, by dłuższy bok zajął fill pikseli z size."""
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    half = max(box[2] - box[0], box[3] - box[1]) * size / fill / 2
    chans = [np.asarray(Image.fromarray(p[..., i].astype(np.float32)).transform(
        (size * 4, size * 4), Image.EXTENT, (cx - half, cy - half, cx + half, cy + half), Image.BICUBIC).resize((size, size), Image.BOX))
        for i in range(4)]
    a = np.clip(chans[3], 0, 1)
    rgb = np.dstack(chans[:3]) / np.maximum(a, 1e-4)[..., None]
    rgb = np.where(a[..., None] > .003, rgb, VOID)
    return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255 + .5).astype(np.uint8))


def palette(img128, stone):
    """Maniera ikon perków: siatka 64x64, tylko rampa kolorów, twarda alfa, obrys 2 px void, piksel x2."""
    s = img128.convert("RGBa").resize((60, 60), Image.BOX).convert("RGBA")
    a = np.zeros((64, 64, 4), np.float32)
    a[2:62, 2:62] = np.asarray(s, np.float32)
    ramp = np.array([TOK[t] if isinstance(t, str) else t for t in RAMP[stone]], np.float32)
    on = a[..., 3] > 127
    x = a[..., :3]
    lo, hi = np.percentile(x[on].mean(1), (3, 98))
    x = np.clip((x - lo) * 235 / (hi - lo) + 14, 0, 255)
    w = np.array([.9, 1.2, .8])
    q = ramp[(((x[:, :, None] - ramp) * w) ** 2).sum(3).argmin(2)]
    out = np.zeros((64, 64, 4), np.uint8)
    out[on] = np.dstack([q, np.full((64, 64), 255)])[on]
    p = np.pad(on, 1)
    near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    out[near & ~on] = TOK["void"] + (255,)
    return Image.fromarray(out).resize((128, 128), Image.NEAREST)


def shadow(img):
    """Miękki cień kontaktowy jako osobna warstwa 512x512 pod kamień."""
    a = np.asarray(img)[..., 3] / 255
    xs = np.where(a.max(0) > .5)[0]
    y = np.where(a.max(1) > .5)[0].max()
    yy, xx = np.mgrid[0:512, 0:512]
    cx, w = (xs.min() + xs.max()) / 2, (xs.max() - xs.min()) / 2
    d = np.hypot((xx - cx) / (w * .95), (yy - (y - 12)) / 30)
    k = blur(np.clip(1.15 - d, 0, 1), 9)
    return Image.fromarray(np.dstack([np.full((512, 512, 3), TOK["void-deep"], np.uint8), (k * 190).clip(0, 255).astype(np.uint8)]))


def main():
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    o = dict(a[2:].split("=") for a in sys.argv[3:])
    out.mkdir(parents=True, exist_ok=True)
    for s in o.get("stones", ",".join(LOOK)).split(","):
        if (raw / f"{s}.f32").exists():
            f, ink = load(raw, s)
            b = bbox(ink)
            side = max(b[2] - b[0], b[3] - b[1])
            big = frame(compose(f, ink, LOOK[s], .010, .0045, side), b, 512, 484)
            big.save(out / f"{s}_512.png")
            shadow(big).save(out / f"{s}_512_cien.png")
            small = frame(compose(f, ink, LOOK[s], .024, .009, side), b, 128, 120)
            small.save(out / f"{s}_128.png")
            palette(small, s).save(out / f"{s}_paleta_128.png")
        n = len(list(raw.glob(f"{s}_f*.f32")))
        if n:
            fr = [load(raw, f"{s}_f{i:02d}") for i in range(n)]
            bs = np.array([bbox(i) for _, i in fr])
            b = (bs[:, 0].min(), bs[:, 1].min(), bs[:, 2].max(), bs[:, 3].max())
            side = max(b[2] - b[0], b[3] - b[1])
            comp = [compose(f, i, LOOK[s], .018, .006, side) for f, i in fr]
            for z in (256, 128):
                strip = Image.new("RGBA", (z * n, z))
                for i, p in enumerate(comp):
                    strip.paste(frame(p, b, z, round(z * .94)), (i * z, 0))
                strip.save(out / f"{s}_petla_{n}x{z}.png")
        print(s, "gotowe")


if __name__ == "__main__":
    main()
