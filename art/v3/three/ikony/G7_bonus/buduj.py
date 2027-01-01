#!/usr/bin/env python3
"""PROPOZYCJE symbolu bonusu zamiast czaszki (31.12.2026) – nic nie wpina do gry, wynik tylko w <roboczy>.
A odcisk „UNDEVIL INC.”, B stempel-przyrząd z odciskiem, C pieczęć lakowa z napisem w otoku, D odcisk BONUS ze znakiem firmy.
Bryły: przepis ikon (gen_icons_painted.py), druk: krój pieczątki firmy (gen_undevil_stamp.py) w tokenach palety, alfa 0/255.
Użycie (z katalogu repo): THREE_DIR=<…>/node_modules/three python3 -B art/v3/three/ikony/G7_bonus/buduj.py <roboczy> [--bez-renderu]
"""
import shutil
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
V3 = HERE.parents[2]
sys.path[:0] = [str(V3)]
import gen_icons_painted as gi  # noqa: E402
import gen_undevil_stamp as us  # noqa: E402

gi.RAMPS["enamel"] = [(0, "scab-deep"), (.10, "scab-dark"), (.26, "scab"), (.48, "blood"), (.82, "alarm")]  # = G4
gi.RAMPS["handle"] = [(0, "scab-deep"), (.20, "scab-dark"), (.46, "gold-dark"), (.90, "flesh")]  # ciepłe drewno gałki
N, K = 84, 12
F = N * K
HALF = [(0, .22), (.22, .23), (.35, .29), (.40, .44), (.41, .64), (.52, .56), (.58, .36), (.54, .14), (.43, .02), (.42, -.18),
        (.34, -.29), (.27, -.33), (.26, -.58), (.16, -.60), (.16, -.42), (.07, -.42), (.07, -.60), (0, -.60)]
EYE = [(.10, -.12), (.11, .07), (.32, .13), (.33, -.10)]


def blank():
    return np.zeros((F, F), np.float32)


def rect(x0, y0, x1, y1):
    return us._poly([(x0 * K, y0 * K), (x1 * K, y0 * K), (x1 * K, y1 * K), (x0 * K, y1 * K)], F, F)


def frame(x0, y0, x1, y1, t):
    return rect(x0, y0, x1, y1) - rect(x0 + t, y0 + t, x1 - t, y1 - t)


def text(s, x0, y0, x1, y1, track=0):
    return us._text(s, "BlackOpsOne-Regular.ttf", [v * K for v in (x0, y0, x1, y1)], F, F, track)


def skull(cx, cy, s):
    """Znak firmy (czaszka z rogami, trzy zęby) o skali s px."""
    put = lambda p, m=1: us._poly([((cx + m * x * s) * K, (cy - y * s) * K) for x, y in p], F, F)  # noqa: E731
    return np.clip(np.maximum(put(HALF), put(HALF, -1)) - put(EYE) - put(EYE, -1), 0, 1)


def tilt(m, deg, k=1.0):
    return cv2.warpAffine(m, cv2.getRotationMatrix2D((F / 2, F / 2), deg, k), (F, F))


def press(img, m, seed, tones=("alarm", "blood", "scab"), wear=.07, outline=True):
    """Odcisk: pokrycie piksela → ton tuszu; połowiczne brzegi ciemniejsze, drobne ubytki gumy; obrys void 1 px."""
    c = m.reshape(N, K, N, K).mean((1, 3))
    blot = us.fbm(N, N, 26, seed)
    blot = (blot - blot.min()) / (blot.max() - blot.min())
    grain = us._grain(N, N, .8, seed + 5)
    solid, half = c > .55, (c > .30) & (c <= .55)
    out = np.asarray(img).copy()
    if outline:
        on = (solid | half).astype(np.uint8)
        ring = (cv2.dilate(on, np.ones((3, 3), np.uint8)) > 0) & (out[..., 3] == 0)
        out[ring] = (*gi.TOK["void"], 255)
    col = lambda t: (*gi.TOK[t], 255)  # noqa: E731
    out[solid] = col(tones[0])
    out[solid & (blot < .32)] = col(tones[1])
    out[half] = col(tones[2])
    out[solid & (grain * .5 + blot * .5 < wear + .13)] = col(tones[2])
    return Image.fromarray(out, "RGBA")


def ring_text(s, r0, r1, mid, step):
    """Napis w otoku: litery między promieniami r0 i r1 (px), środek pod kątem mid°, co step° (ujemny: czytany od dołu)."""
    out, h = blank(), r1 - r0
    for i, ch in enumerate(s):
        a = mid + (i - (len(s) - 1) / 2) * step - (step * .32 if ch == "." else 0)
        up = step > 0
        w = h * (.42 if ch in "I." else .86)
        y = N / 2 - r1 if up else N / 2 + r0
        g = rect(N / 2 - .9, y + h - 2, N / 2 + .9, y + h) if ch == "." else text(ch, N / 2 - w / 2, y, N / 2 + w / 2, y + h)
        out = np.maximum(out, tilt(g, -a if up else 180 - a))
    return out


def main():
    work = Path(next(a for a in sys.argv[1:] if not a.startswith("--"))).resolve()
    stage = work / "scena"
    stage.mkdir(parents=True, exist_ok=True)
    for f in ("kit.js", "coin.js", "render.mjs", "index.html"):
        shutil.copy(gi.SRC / f, stage / f)
    for n in ("g7.js", "g7.json"):
        shutil.copy(HERE / n, stage / n)
    gi.SRC = stage
    sys.argv.insert(1, "g7")
    gi.main()
    empty = Image.new("RGBA", (N, N))
    a = np.maximum(frame(3, 22, 81, 62, 2.6), text("UNDEVIL", 7.5, 27, 76.5, 45.5, 30))
    a = np.maximum(a, np.maximum(rect(7.5, 49, 53, 53), rect(7.5, 55, 53, 57)))
    a = np.maximum(a, text("INC.", 56, 48, 76.5, 57.5, 40))
    press(empty, tilt(a, 7, .93), 41).save(work / "A.png")
    b = np.maximum(text("UNDEVIL", 8, 61, 76, 74, 30), rect(8, 76.5, 76, 79))
    press(Image.open(work / "B_body.png"), b, 43).save(work / "B.png")
    c = np.maximum(skull(42, 41.5, 18), np.maximum(ring_text("UNDEVIL", 23.5, 33, 0, 24), ring_text("INC.", 23.5, 33, 174, -21)))
    yy, xx = np.mgrid[0:F, 0:F] / K - N / 2
    groove = (np.abs(np.hypot(xx, yy) - 21) < .75).astype(np.float32)
    body = press(Image.open(work / "C_body.png"), groove, 47, ("scab", "scab", "scab-dark"), 0, False)
    press(body, c, 47, ("bone", "bone", "bone-shade"), 0, False).save(work / "C.png")
    d = np.maximum(frame(5, 11, 79, 73, 3), skull(42, 29.5, 21))
    for x0, x1 in ((11, 26), (58, 73)):
        d = np.maximum(d, np.maximum(rect(x0, 24, x1, 28), rect(x0, 31, x1, 33)))
    d = np.maximum(d, text("BONUS", 10, 47, 74, 68, 20))
    press(empty, tilt(d, 6, .93), 53).save(work / "D.png")


if __name__ == "__main__":
    main()
