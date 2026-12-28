#!/usr/bin/env python3
"""Boss 3, krok 3: malowanie klatek z three.js i pakowanie tasm.

python3 paint.py KATALOG [--gra]  ->  KATALOG/boss_<id>_<stan>.png; --gra: takze assets/ (tasmy, sprite, .tres)
Plamy (Kuwahara na 8 wycinkach), mgla u stop w petli, miekki brzeg, ziarno papieru; wszystko stale miedzy klatkami.
"""
import json
import shutil
import sys
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[5]
SCALE = 0.5  # render -> tasma
ANCHOR = (320, 400)
TAPE = 0.85  # malowane w 640x430, tasma 544x366
ID = "boss_fig_overtime"  # data/bosses.json, 3. wpis puli random
STATES = {
    "idle": (8, True, [1] * 12, None),
    "walk": (9.6, True, [1] * 16, None),
    "attack": (10, True, [1, 1, 1, 1, 2, 1, 1, 1, 1, 1], 5),
    "hit": (12, False, [1, 1, 1, 1], 0),
    "die": (10, False, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2], 6),
}


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def field(h, w, cell, seed):
    r = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    for o in range(4):
        c = max(2, int(cell / 2**o))
        n = r.random((h // c + 4, w // c + 4)).astype(np.float32)
        out += cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC) / 2**o
    return (out - out.mean()) / out.std()


def daubs(img, r=4):
    """Plaskie pociagniecia: srednia z najspokojniejszego z 8 wycinkow (RGBA premultiplied)."""
    size = 2 * r + 1
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    ang = np.arctan2(yy, xx)
    num, den = 0, 0
    lum = img[..., :3].sum(2) + img[..., 3]
    for k in range(8):
        d = np.abs((ang - k * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi)
        ker = ((d < 0.62) & (xx**2 + yy**2 <= r * r + 1)).astype(np.float32) * np.exp(-(xx**2 + yy**2) / (r * r * 1.4))
        ker[r, r] = 1
        ker /= ker.sum()
        assert ker.shape == (size, size)
        m = cv2.filter2D(img, -1, ker, borderType=cv2.BORDER_CONSTANT)
        v = cv2.filter2D(lum * lum, -1, ker) - cv2.filter2D(lum, -1, ker) ** 2
        q = 1 / (1e-4 + np.clip(v, 0, None)) ** 2
        num, den = num + m * q[..., None], den + q
    return num / den[..., None]


def over(top, bot):
    return top + bot * (1 - top[..., 3:])


class Mist:
    """Mgla u stop: dwie warstwy szumu plyna w tyl i przenikaja sie, wiec petla sie zamyka."""

    def __init__(self, h, w):
        self.h, self.w = h, w
        self.n = [field(h, w * 3, 46, 31), field(h, w * 3, 30, 32)]
        self.yy, self.xx = np.mgrid[0:h, 0:w].astype(np.float32)

    def at(self, p, front):
        s, out = self.n[int(front)], 0
        for k in (0, 0.5):
            u = (p + k) % 1
            x = int(self.w * 0.6 + u * 64 + k * 170)
            out = out + s[:, x:x + self.w] * (1 - abs(2 * u - 1))
        gx = np.exp(-((self.xx - ANCHOR[0] + 8) / (128 if front else 150)) ** 2 * 1.3)
        mid = ANCHOR[1] - (4 if front else 14)
        gy = np.exp(-((self.yy - mid) / (14 if front else 26)) ** 2)
        a = np.clip(gx * gy * (0.62 + 0.5 * out), 0, 1) * (0.62 if front else 0.55)
        a *= smooth(self.h - 1 - self.yy, 0, 10)
        t = np.clip(0.4 + 0.28 * out, 0, 1)[..., None]
        c = np.array([0.36, 0.25, 0.235]) * (1 - t) + np.array([0.74, 0.52, 0.43]) * t
        return np.dstack([c * a[..., None], a]).astype(np.float32)


def frames(src, state):
    out = []
    for f in sorted(Path(src).glob(f"f_{state}_*.png")):
        im = cv2.imread(str(f), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
        im[..., :3] *= im[..., 3:]
        out.append(im)
    return out


def paint(im, mist, p, fade):
    im = daubs(im, 4) * 0.72 + cv2.GaussianBlur(im, (0, 0), 0.9) * 0.28
    im = cv2.resize(im, None, fx=SCALE, fy=SCALE, interpolation=cv2.INTER_AREA)
    h, w = im.shape[:2]
    # rabek wtapia sie we mgle
    im = im * (1 - 0.8 * smooth(mist.yy + 5 * mist.n[1][:, :w], ANCHOR[1] - 26, ANCHOR[1] + 6))[..., None]
    a = im[..., 3:]
    c = im[..., :3] / np.maximum(a, 1e-3)
    # shader stwora w grze rozjasnia cialo: polcienie ciemniej, zarzace sie szklo bez zmian
    lum = c.mean(2, keepdims=True)
    c = c * (0.6 + 0.42 * smooth(lum, 0.34, 0.74))
    grain = cv2.GaussianBlur(np.random.default_rng(7).normal(0, 1, (h, w)).astype(np.float32), (0, 0), 0.8)
    c = np.clip(c * (1 + 0.035 * grain[..., None]), 0, 1)
    im = np.dstack([c * a, a]).astype(np.float32)
    im = over(im, mist.at(p, False) * fade)
    im = over(mist.at(p, True) * fade, im)
    return np.clip(im, 0, 1)


def save(path, im):
    a = im[..., 3:]
    c = np.where(a > 0.004, im[..., :3] / np.maximum(a, 0.004), 0)
    im = np.dstack([c, np.where(a > 0.012, a, 0)])
    cv2.imwrite(str(path), (np.clip(im, 0, 1) * 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])


def install(src, meta):
    anim = ROOT / "assets/anim/boss" / ID
    anim.mkdir(exist_ok=True)
    shutil.copy(src / f"{ID}.png", ROOT / f"assets/sprites/v3/cellar/{ID}.png")
    n = len(STATES) + sum(meta[s]["frames"] for s in STATES) + 1
    ext, sub, sets, k = [], [], [], 0
    for i, s in enumerate(STATES, 1):
        shutil.copy(src / f"{ID}_{s}.png", anim / f"{ID}_{s}.png")
        m = meta[s]
        w, h = m["size"]
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/anim/boss/{ID}/{ID}_{s}.png" id="{i}"]\n')
        fr = []
        for f, d in enumerate(m["durations"]):
            k += 1
            sub.append(
                f'\n[sub_resource type="AtlasTexture" id="AtlasTexture_{k}"]\natlas = ExtResource("{i}")\n'
                f"region = Rect2({f * w}, 0, {w}, {h})\nfilter_clip = true\n"
            )
            fr.append(f'{{\n"duration": {float(d)},\n"texture": SubResource("AtlasTexture_{k}")\n}}')
        loop = str(m["loop"]).lower()
        sets.append(
            f'{{\n"frames": [{", ".join(fr)}],\n"loop": {loop},\n"name": &"{ID}_{s}",\n"speed": {float(m["fps"])}\n}}'
        )
    head = f'[gd_resource type="SpriteFrames" load_steps={n} format=3]\n\n'
    text = head + "".join(ext) + "".join(sub) + "\n[resource]\nanimations = [" + ", ".join(sets) + "]\n"
    (anim / f"{ID}.tres").write_text(text)


def main(src, game):
    meta, still = {}, None
    for s, (fps, loop, dur, hit) in STATES.items():
        fr = frames(src, s)
        assert len(fr) == len(dur), (s, len(fr))
        h, w = (int(round(v * SCALE)) for v in fr[0].shape[:2])
        mist = Mist(h, w)
        out = []
        for i, im in enumerate(fr):
            p = i / len(fr)
            fade = 1.0 if s != "die" else 1 + 0.5 * smooth(i, 3, 6) - 1.5 * smooth(i, 7, 11)
            o = paint(im, mist, p, fade)
            out.append(cv2.resize(o, (round(w * TAPE), round(h * TAPE)), interpolation=cv2.INTER_AREA))
        h, w = out[0].shape[:2]
        edge = max(max(o[0, :, 3].max(), o[:, 0, 3].max(), o[:, -1, 3].max()) for o in out)
        print(s, len(out), (w, h), "krycie na brzegu kadru %.2f" % edge)
        save(Path(src) / f"{ID}_{s}.png", np.hstack(out))
        if s == "idle":
            still = out[0]
            ys = np.where((still[..., 3] > 0.5).any(1))[0]
            meta["figure_h"] = int(ys[-1] - ys[0] + 1)
        meta[s] = {"size": [w, h], "frames": len(out), "fps": fps, "loop": loop, "durations": dur, "hit_frame": hit}
    # sprite zapasowy: BossFigure rysuje go x2,5, wysokosc jak boss_main (ok. 104 px)
    k = 104 / meta["figure_h"]
    size = (round(still.shape[1] * k), round(still.shape[0] * k))
    still = cv2.resize(still, size, interpolation=cv2.INTER_AREA)
    save(Path(src) / f"{ID}.png", still)
    meta["still"] = list(size)
    # gra mierzy obrys sprite'a po kazdym kryjacym pikselu (CellarArt.bbox)
    rows = np.where((cv2.imread(str(Path(src) / f"{ID}.png"), cv2.IMREAD_UNCHANGED)[..., 3] > 0).any(1))[0]
    meta["figure_h"] = round((rows[-1] - rows[0] + 1) / k)
    meta["anchor"] = [round(v * TAPE) for v in ANCHOR]
    (Path(src) / "meta.json").write_text(json.dumps(meta))
    print(meta)
    if game:
        install(Path(src), meta)


if __name__ == "__main__":
    main(sys.argv[1], "--gra" in sys.argv)
