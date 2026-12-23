#!/usr/bin/env python3
"""ZASTĘPCZE malowane tła panelu Maszyny (1548×1080), po jednym na Maszynę.

Źródło: kadry autora art/v3/src/level_art/kadry/*.png (~505×335).
Wynik:  assets/sprites/v3/machine_backdrops/machine_backdrop_<id>.png
Użycie: python3 art/v3/gen_machine_backdrops.py [id ...]
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/src/level_art/kadry"
OUT = ROOT / "assets/sprites/v3/machine_backdrops"
W, H = 1548, 1080
STAGE = (525, 590)  # środek dużej Maszyny w panelu

# id: (rodzaj, kadr, odbicie, motyw w kadrze (0..1 po ew. odbiciu), gdzie motyw w panelu (px), skala ponad „cover")
# Motyw = główny kształt kadru; ma wystawać nad albo zza Maszyny, nie chować się pod drukiem.
TABLE = {
    "acid_vat":       ("verdict", "a2_3", True,  (0.30, 0.40), (420, 400), 1.06),
    "great_wheel":    ("verdict", "a3_7", True,  (0.39, 0.28), (525, 330), 1.22),
    "iron_maiden":    ("verdict", "a2_6", True,  (0.16, 0.36), (215, 390), 1.04),
    "sand_cage":      ("verdict", "a1_3", False, (0.59, 0.46), (860, 350), 1.10),
    "breath_chamber": ("penance", "a2_9", True,  (0.40, 0.45), (525, 480), 1.04),
    "cage_of_shame":  ("penance", "a1_8", False, (0.585, 0.30), (800, 330), 1.08),
    "glass_walk":     ("penance", "a1_2", False, (0.51, 0.32), (700, 330), 1.04),
    "needle_chair":   ("penance", "a2_2", False, (0.58, 0.72), (800, 740), 1.06),
    "blood_jar":      ("trial",   "a1_4", False, (0.50, 0.30), (525, 330), 1.10),
    "clock_collar":   ("trial",   "a2_5", False, (0.545, 0.32), (525, 350), 1.12),
    "coil_of_fate":   ("trial",   "a3_4", False, (0.47, 0.50), (525, 500), 1.10),
    "key_chest":      ("trial",   "a2_8", False, (0.27, 0.45), (330, 470), 1.06),
}

# Barwa cieni i świateł (RGB 0..1), siła zabarwienia, nasycenie wejścia, docelowa jasność świateł
MOOD = {
    "verdict": ((0.105, 0.082, 0.120), (0.56, 0.17, 0.21), 0.45, 0.72, 0.37),
    "penance": ((0.090, 0.098, 0.118), (0.36, 0.55, 0.38), 0.45, 0.75, 0.42),
    "trial":   ((0.100, 0.088, 0.130), (0.50, 0.38, 0.52), 0.20, 1.02, 0.42),
}
LUMA = np.array([0.299, 0.587, 0.114], np.float32)


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def blur(a, s):
    return cv2.GaussianBlur(a, (0, 0), s, borderType=cv2.BORDER_REFLECT)


def kuwahara(img, r):
    """Pociągnięcia pędzla: 8 obróconych wycinków, waga odwrotna do wariancji (gładkie masy, ostry brzeg)."""
    n, k = 8, 2 * r + 1
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    ang, rad = np.arctan2(yy, xx), np.hypot(xx, yy)
    num, den = np.zeros_like(img), np.zeros(img.shape[:2], np.float32)
    for i in range(n):
        d = np.angle(np.exp(1j * (ang - i * 2 * np.pi / n)))
        ker = np.exp(-(d / 0.42) ** 2) * np.exp(-(rad / (0.55 * r)) ** 2) * (rad <= r)
        ker = (ker / ker.sum()).astype(np.float32).reshape(k, k)
        m = cv2.filter2D(img, -1, ker, borderType=cv2.BORDER_REFLECT)
        v = (cv2.filter2D(img * img, -1, ker, borderType=cv2.BORDER_REFLECT) - m * m).clip(0).sum(2)
        w = 1.0 / (1.0 + (v * 5000.0) ** 2 + v * 5000.0)
        num += m * w[..., None]
        den += w
    return num / den[..., None]


def place(img, focus, target, zoom):
    """Powiększenie Lanczos i ustawienie motywu; brak obrazu za prawą krawędzią (pod drukiem) = odbicie."""
    h, w = img.shape[:2]
    s = max(W / w, H / h) * zoom
    big = cv2.resize(img, None, fx=s, fy=s, interpolation=cv2.INTER_LANCZOS4)
    bh, bw = big.shape[:2]
    x = max(0, int(focus[0] * bw - target[0]))
    y = int(np.clip(focus[1] * bh - target[1], 0, bh - H))
    pad = max(0, x + W - bw)
    if pad:
        big = cv2.copyMakeBorder(big, 0, 0, 0, pad, cv2.BORDER_REFLECT)
    return big[y:y + H, x:x + W]


def fog(rng):
    f = np.zeros((H, W), np.float32)
    for cell, amp in ((260, 1.0), (120, 0.5), (55, 0.22)):
        n = rng.random((H * 2 // cell + 3, W // cell + 3)).astype(np.float32)
        f += amp * cv2.resize(n, (W, H), interpolation=cv2.INTER_CUBIC)
    return (f - f.min()) / np.ptp(f)


def palette256(rgb):
    """Paleta z k-średnich na histogramie spłaszczonym (rzadkie światła też dostają odcienie)."""
    q, n = np.unique(rgb.reshape(-1, 3) >> 1, axis=0, return_counts=True)
    rng = np.random.default_rng(1)
    pick = rng.choice(len(q), 40000, p=n ** 0.4 / (n ** 0.4).sum())
    cv2.setRNGSeed(1)
    crit = (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 20, 0.2)
    _, _, c = cv2.kmeans(q[pick].astype(np.float32) * 2 + 1, 256, None, crit, 1, cv2.KMEANS_PP_CENTERS)
    pal = Image.new("P", (1, 1))
    pal.putpalette(c.round().clip(0, 255).astype(np.uint8).tobytes())
    return pal


def make(mid):
    family, frame, flip, focus, target, zoom = TABLE[mid]
    rng = np.random.default_rng(sum(map(ord, mid)))
    raw = cv2.imread(str(SRC / f"{frame}.png"))[4:-4, 4:-4]
    raw = cv2.cvtColor(raw, cv2.COLOR_BGR2RGB)
    if flip:
        raw = raw[:, ::-1].copy()
    raw = cv2.bilateralFilter(raw, 5, 14, 2.0).astype(np.float32) / 255
    img = place(raw, focus, target, zoom).clip(0, 1)
    img = blur(img, 1.8)                       # schodki z małego kadru
    img = kuwahara(img, 6)                     # plamy farby
    img = kuwahara(img, 4).clip(0, 1)

    # nastrój: ściągnięcie świateł + zabarwienie cieni i świateł barwą rodzaju
    dark, light, tint, sat, top = MOOD[family]
    l = (img @ LUMA)[..., None]
    warm = smooth(blur(img[..., 0] - np.maximum(img[..., 1], img[..., 2]), 3), 0.05, 0.16)[..., None]
    if family == "penance":                    # czerwony witraż/ogień w zieleni zostaje czerwony
        tint = tint * (1 - 0.8 * warm)
    img = l + (img - l) * sat
    hi = np.percentile(l, 99.0)
    t = np.clip(l / hi, 0, 1.25)
    grad = np.array(dark, np.float32) + (np.array(light, np.float32) - np.array(dark, np.float32)) * t ** 1.15
    img = img * (1 - tint) + grad * tint
    gain = top / np.percentile(img @ LUMA, 99.0)
    img = img * min(1.15, gain)

    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    base = np.array(dark, np.float32)
    # miejsce na Maszynę: mniej szczegółu i kontrastu, ciemniej; poświata zostaje na obrzeżu
    d = np.hypot((xx - STAGE[0]) / 370, (yy - STAGE[1]) / 390)
    calm = (1 - smooth(d, 0.45, 1.15))[..., None]
    soft = blur(img, 26)
    img = img * (1 - 0.62 * calm) + soft * 0.62 * calm
    img = img * (1 - 0.40 * calm)
    # druk po prawej
    right = smooth(xx, 860, 1130)[..., None]
    img = img * (1 - 0.45 * right) + blur(img, 9) * 0.45 * right
    img = img * (1 - 0.52 * right) + base * 0.10 * right
    # mgła przy dole, za Maszyną i pod nią
    f = fog(rng)
    mist = (smooth(yy, 700, 930) * (0.35 + 0.65 * f))[..., None]
    mcol = base * 1.35 + np.array(light, np.float32) * 0.10
    img = img * (1 - 0.62 * mist) + mcol * 0.62 * mist
    # winieta
    v = np.ones((H, W), np.float32)
    for dist, width in ((xx, 330), (W - 1 - xx, 330), (yy, 330), (H - 1 - yy, 300)):
        v *= 0.42 + 0.58 * np.sin(np.clip(dist / width, 0, 1) * np.pi / 2)
    v = v[..., None]
    img = img * v + np.array((0.065, 0.060, 0.080), np.float32) * (1 - v)

    # płótno: delikatny splot i ziarno, tylko jasność
    grain = blur(rng.normal(0, 1, (H, W)).astype(np.float32), 0.8)
    warp = blur(rng.normal(0, 1, (H, W)).astype(np.float32), 0.6)
    weave = cv2.blur(warp, (1, 9)) + cv2.blur(warp[::-1], (9, 1))
    img = img * (1 + 0.022 * grain / grain.std() + 0.016 * weave / weave.std())[..., None]
    out = Image.fromarray((img.clip(0, 1) * 255 + 0.5).astype(np.uint8))
    # 256 barw z rozproszeniem: plik < 1,5 MB, bez pasów w ciemnych przejściach
    out = out.quantize(palette=palette256(np.asarray(out)), dither=Image.Dither.FLOYDSTEINBERG)
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"machine_backdrop_{mid}.png"
    out.save(path, optimize=True)
    print(f"{mid:15s} {frame} {family:8s} {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    for m in sys.argv[1:] or TABLE:
        make(m)
