#!/usr/bin/env python3
"""Klatki z render.mjs → assets/sprites/v3/bonus_entry/.  python3 pack.py <katalog z blast, blast_seal, slam, wax, seal>

blast, blast_seal: arkusz 6×6 klatek 640×480 (kanały = żar, światło dymu, krycie – barwy nadaje shaders/bonus_blast).
slam, wax: klatki przycięte i ułożone półkami jak ../controller/pack.py (+ .json z położeniami).
seal: pieczęć pocięta na kawałki (Woronoj z poszarpanym brzegiem), atlas + .json: [x, y, w, h, środek dx, dy]."""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "controller"), str(HERE.parents[1])]
import gen_undevil_stamp as g  # noqa: E402
import pack as cp  # noqa: E402  (../controller/pack.py)

OUT = HERE.parents[3] / "assets/sprites/v3/bonus_entry"
SHARDS = 17


def blast(src, name):
    files = sorted((src / name).glob("f_*.png"))
    sheet = Image.new("RGB", (6 * 640, 6 * 480))
    for i, f in enumerate(files):
        sheet.paste(Image.open(f).convert("RGB"), (i % 6 * 640, i // 6 * 480))
    sheet.save(OUT / f"bonus_{name}.webp", quality=90, method=5)
    print(name, sheet.size, (OUT / f"bonus_{name}.webp").stat().st_size // 1024, "KB")


def brush(im):
    """Plamy pędzla (Kuwahara 3×3 w czterech ćwiartkach) i 960 px szerokości – mniejszy arkusz, miękko jak ilustracje."""
    a = np.asarray(cp.premul(im.resize((960, 540), Image.LANCZOS))).astype(np.float32)
    m = cv2.blur(a, (3, 3))
    v = (cv2.blur(a * a, (3, 3)) - m * m).sum(-1)
    best, var = m.copy(), np.full(v.shape, 1e9, np.float32)
    for dx in (-1, 1):
        for dy in (-1, 1):
            q, w = np.roll(m, (dy, dx), (0, 1)), np.roll(v, (dy, dx), (0, 1))
            k = w < var
            best[k], var[k] = q[k], w[k]
    # rozżarzone krawędzie wracają do palety: bez pomarańczu i żółci (zieleń nie wyższa od błękitu)
    best[..., 1] = np.minimum(best[..., 1], best[..., 2] * 1.02)
    al = np.maximum(best[..., 3:], 1)
    best[..., :3] = np.minimum(best[..., :3] / al * 255, 255)
    if best[..., 3].max() <= cp.MIN_A:  # pusta klatka: pack przycina do rysunku – zostaje jeden prawie niewidoczny piksel
        best[270, 480] = (0, 0, 0, cp.MIN_A + 1)
    return Image.fromarray(best.round().clip(0, 255).astype(np.uint8), "RGBA")


def slam(src, name):
    tmp = src / f"{name}_brush"
    tmp.mkdir(exist_ok=True)
    for f in (src / name).glob("f_*.png"):
        brush(Image.open(f)).save(tmp / f.name)
    cp.OUT, cp.HIT, cp.REST, cp.TAPE, cp.TOTAL = OUT, *[10 ** 6] * 4
    files = sorted(tmp.glob("f_*.png"))
    if name == "wax":  # przed pęknięciem i na „ostrej klatce” nic nie leci
        files = files[14:-1]
    rows = cp.pack(files, f"bonus_{name}", 4096)
    (OUT / f"bonus_{name}.json").write_text("[\n" + ",\n".join("  " + json.dumps(r) for r in rows) + "\n]\n")


def paint(rgb):
    """Lak w barwach gry i plamach pędzla: Kuwahara, potem jasność → rampa krwi z palety."""
    y = rgb @ np.array([0.45, 0.4, 0.15], np.float32)
    k, best, var = 9, None, None
    m, q = cv2.blur(y, (k, k)), cv2.blur(y * y, (k, k))
    v = q - m * m
    for dx in (-4, 4):
        for dy in (-4, 4):
            a, b = np.roll(m, (dy, dx), (0, 1)), np.roll(v, (dy, dx), (0, 1))
            best, var = (a, b) if best is None else (np.where(b < var, a, best), np.minimum(b, var))
    y = np.clip((best * 0.75 + y * 0.25) / 255, 0, 1)
    n = round(len(y) * 4.35 / 6.4)  # znak jaśniejszy od tła pieczęci
    s, o = np.asarray(Image.open(HERE / "seal_mask.png").resize((n, n)), np.float32) / 255, (len(y) - n) // 2
    y -= 0.05
    y[o:o + n, o:o + n] += cv2.GaussianBlur(s, (0, 0), 2) * 0.10
    ramp = [(0.0, "0d0c0f"), (0.10, "2a1517"), (0.20, "4a1618"), (0.29, "6e1719"), (0.36, "9a1414"), (0.44, "ac1717"), (0.60, "ef1a1a"),
            (0.80, "d8b5b5"), (1.0, "f3d8d8")]
    xs = [r[0] for r in ramp]
    return np.dstack([np.interp(y, xs, [int(r[1][i:i + 2], 16) for r in ramp]) for i in (0, 2, 4)]).astype(np.float32)


def seal(src):
    im = np.asarray(Image.open(src / "seal/f_000.png").convert("RGBA")).astype(np.float32)
    im[..., :3] = paint(im[..., :3])
    H, W = im.shape[:2]
    Image.fromarray(im.clip(0, 255).astype(np.uint8), "RGBA").resize((800, 800), Image.LANCZOS).save(OUT / "bonus_seal_whole.png", optimize=True)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    r = np.random.default_rng(12)
    # punkty: 5 w środku, reszta na brzegu – pęka jak talerz, promieniście
    pts = [(W / 2 + 150 * np.cos(a), H / 2 + 150 * np.sin(a)) for a in np.arange(5) * 1.2566 + r.random(5) * 0.6]
    pts += [(W / 2 + q * np.cos(a), H / 2 + q * np.sin(a)) for a, q in
            zip(np.arange(SHARDS - 5) * 6.2832 / (SHARDS - 5) + r.random(SHARDS - 5) * 0.3, 360 + r.random(SHARDS - 5) * 90)]
    wx, wy = [(g.fbm(W, H, 120, s, 3) - 0.5) * 120 for s in (3, 9)]
    d = np.stack([np.hypot(xx + wx - x, yy + wy - y) for x, y in pts])
    lab = d.argmin(0)
    tiles, pos = [], []
    for k in range(SHARDS):
        m = nd.binary_opening((lab == k) & (im[..., 3] > 100), iterations=2)
        soft = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 4)
        gx, gy = cv2.Sobel(soft, cv2.CV_32F, 1, 0), cv2.Sobel(soft, cv2.CV_32F, 0, 1)
        rim = np.clip((gx + gy) * 1.4, -0.7, 0.45)[..., None]  # przełom: jasny od góry-lewej, ciemny od dołu-prawej
        cut = (nd.distance_transform_edt(lab == k) < 16)[..., None]
        c = im[..., :3] * (1 + rim * cut) + np.maximum(rim, 0) * cut * np.array([60, 8, 8])
        a = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 0.8) * im[..., 3]
        ys, xs = np.where(a > 8)
        x0, x1, y0, y1 = xs.min() - 2, xs.max() + 3, ys.min() - 2, ys.max() + 3
        t = np.dstack([np.clip(c, 0, 255), a])[y0:y1, x0:x1].astype(np.uint8)
        cx, cy = nd.center_of_mass(m)[::-1]
        tiles.append(Image.fromarray(t, "RGBA"))
        pos.append((x0 - cx, y0 - cy, cx - W / 2, cy - H / 2))
    x = y = row = 0
    rows, at = [], []
    for t in tiles:
        if x + t.width > 2048:
            x, y, row = 0, y + row + 2, 0
        at.append((x, y))
        x, row = x + t.width + 2, max(row, t.height)
    sheet = Image.new("RGBA", (2048, y + row))
    for t, p, q in zip(tiles, at, pos):
        sheet.paste(t, p)
        rows.append([*p, *t.size, *[round(float(v), 1) for v in q]])
    sheet.save(OUT / "bonus_seal.png", optimize=True)
    (OUT / "bonus_seal.json").write_text("[\n" + ",\n".join("  " + json.dumps(r) for r in rows) + "\n]\n")
    print("seal", sheet.size)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    src = Path(sys.argv[1])
    for n in sys.argv[2:] or ["blast", "blast_seal", "slam", "wax", "seal"]:
        seal(src) if n == "seal" else (slam if n in ("slam", "wax") else blast)(src, n)
