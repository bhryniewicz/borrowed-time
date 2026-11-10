#!/usr/bin/env python3
"""Klatki demona w fazach 2–3 (A4, 09.11.2026) – z popiersi i miniatur v3 (assets/Demon/pN/).

Uruchom: python3 art/anim_v3/src/_gen_demon.py   (zapisuje taśmy źródłowe do art/anim_v3/src/)
Potem:   python3 -I tools/art/anim_v3.py build demon_counter demon_avatar

Kadr Lady 237×256 jak taśmy p1 z paczki v3 (popiersie 888×960 → 191×206, wklejone w (23, 25));
oddech spoczynku = rozciągnięcie do 207 px wys. (y 26 / y 23) jak w v3. Spojrzenia = przenikanie
c → l/r/p w 4 krokach (0, 1/3, 2/3, 1) jak w v3. Mówienie w fazie 2–3 = otwarcie szczęki siatką (MESH),
bo v3 nie ma popiersia „mówi” – dolna część paszczy rozciągnięta pionowo, granice nieruchome.
Awatar 199×199 = miniatura 192 wklejona w (3, 3), jak w v3.
"""
from __future__ import annotations

import glob
import math
import os
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
V3 = Path(os.environ.get("BT_V3_ROOT") or ROOT.parent / "borrowed-time-v3-game")
OUT = Path(__file__).resolve().parent


def bust(p: int, b: str) -> Image.Image:
    f = glob.glob(str(V3 / f"assets/Demon/p{p}/bust-{b}.*"))[0]
    return Image.open(f).convert("RGBA")


def smooth(t: float) -> float:
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def warp(im: Image.Image, field, step: int = 6) -> Image.Image:
    """Siatka: piksel wyjścia (x, y) bierze piksel źródła (x - dx, y - dy); field(x, y) -> (dx, dy)."""
    W, H = im.size
    mesh = []
    for y0 in range(0, H, step):
        for x0 in range(0, W, step):
            x1, y1 = min(x0 + step, W), min(y0 + step, H)
            q = []
            for (x, y) in ((x0, y0), (x0, y1), (x1, y1), (x1, y0)):
                dx, dy = field(x, y)
                q += [x - dx, y - dy]
            mesh.append(((x0, y0, x1, y1), q))
    return im.transform(im.size, Image.MESH, mesh, Image.BICUBIC)


def jaw_field(cx, lip, chin, bottom, rx, amount):
    """Szczęka: punkty poniżej `lip` przesuwają się w dół o `amount` (do `chin`), potem płynnie wracają
    do 0 na `bottom`; poziomo miękko w promieniu rx. Ujemne amount = zamykanie."""
    def f(x, y):
        wx = 1 - smooth((abs(x - cx) - rx * 0.55) / (rx * 0.45))
        if y <= lip:
            g = 0.0
        elif y <= chin:
            g = smooth((y - lip) / max(1.0, (chin - lip) * 0.35))
        else:
            g = 1 - smooth((y - chin) / max(1.0, bottom - chin))
        return 0.0, amount * wx * g
    return f


# miejsca szczęki w popiersiu 888×960 (patrz siatka w raporcie A4)
JAW = {
    2: dict(cx=447, lip=432, chin=520, bottom=600, rx=135),
    3: dict(cx=445, lip=470, chin=700, bottom=800, rx=175),
}


def jaw(p: int, b: str, amount: float) -> Image.Image:
    return warp(bust(p, b), jaw_field(amount=amount, **JAW[p]))


def counter_frame(im: Image.Image, stretch: int = 0) -> Image.Image:
    """Popiersie 888×960 → kadr Lady 237×256 (jak v3 p1). stretch: 0 / +1 (niżej) / -1 (wyżej, oddech)."""
    c = Image.new("RGBA", (237, 256), (0, 0, 0, 0))
    if stretch == 0:
        c.alpha_composite(im.resize((191, 206), Image.LANCZOS), (23, 25))
    else:
        c.alpha_composite(im.resize((191, 207), Image.LANCZOS), (23, 26 if stretch > 0 else 23))
    return c


def hstrip(frames):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


def save(name: str, frames) -> None:
    p = OUT / f"{name}.png"
    img = hstrip(frames)
    if p.exists():
        old = Image.open(p).convert("RGBA")
        if old.size == img.size and old.tobytes() == img.tobytes():
            print(f"{name}: bez zmian")
            return
    img.save(p, optimize=True)
    print(f"{name}: zapisano {len(frames)} kl. {frames[0].size}")


def mini(p: int, m: str) -> Image.Image:
    c = Image.new("RGBA", (199, 199), (0, 0, 0, 0))
    c.paste(Image.open(V3 / f"assets/Demon/p{p}/mini-{m}.png").convert("RGBA"), (3, 3))
    return c


def counter_phase(p: int) -> None:
    c = bust(p, "c")
    save(f"demon_counter_idle_p{p}", [counter_frame(c, s) for s in (0, 1, 1, 0, -1, -1)])
    for name, b in (("look_left", "l"), ("look_right", "r"), ("pleased", "p")):
        t = bust(p, b)
        save(f"demon_counter_{name}_p{p}",
             [counter_frame(Image.blend(c, t, k)) for k in (0.0, 1 / 3, 2 / 3, 1.0)])
    if p == 2:
        o1, o2 = counter_frame(jaw(2, "c", 34)), counter_frame(jaw(2, "c", 20))
        save("demon_counter_talk_p2", [counter_frame(c), o1, counter_frame(c), o2])
        p3 = counter_frame(bust(3, "c"))
        save("demon_counter_angry_talk_p2", [p3, o1, p3, o1])
    else:
        o1, o2 = counter_frame(jaw(3, "c", 40)), counter_frame(jaw(3, "c", 22))
        save("demon_counter_talk_p3", [counter_frame(c), o1, counter_frame(c), o2])
        wide = counter_frame(jaw(3, "c", 64))
        save("demon_counter_angry_talk_p3", [wide, counter_frame(c), wide, o1])


def avatar_phase(p: int) -> None:
    save(f"demon_avatar_talk_p{p}", [mini(p, "speaking"), mini(p, "neutral")])
    save(f"demon_avatar_angry_talk_p{p}", [mini(p, "angry"), mini(3, "angry") if p < 3 else mini(3, "neutral")])


def main() -> int:
    for p in (2, 3):
        counter_phase(p)
        avatar_phase(p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
