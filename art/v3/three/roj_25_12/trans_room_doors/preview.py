#!/usr/bin/env python3
"""python3 preview.py <katalog roboczy> -> podglad.png, podglad.gif: złożone przejścia na polu gry 1401×1080."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
A = ROOT / "assets/sprites/v3"
W = Path(sys.argv[1])
P = lambda n: Image.open(A / f"roj/trans_room_doors_{n}.png").convert("RGBA")
FW, FH, WALL = 1401, 1080, 144
floor, wall = (Image.open(A / f"cellar/cellar_{n}_v4.png").convert("RGBA") for n in ("floor", "wall"))
old = floor.crop((0, 0, FW, FH)); old.alpha_composite(wall.crop((0, 0, FW, 184)))
new = Image.open(A / "roj/bg3d_a_pix.png").convert("RGBA").resize((1548, 1080), Image.NEAREST).crop((0, 0, FW, FH))
T = {f"{d}_{s}": P(f"{d}_{s}") for d in ("side", "top", "bottom") for s in ("open", "close")}
T |= {k: P(k) for k in ("wall_v", "wall_h", "wall_v_tile", "dust_v", "dust_h")}
N = {"dust_v": 7, "dust_h": 7}
FLIP = Image.FLIP_LEFT_RIGHT


def fr(n, i, flip=False):
    im = T[n]; w = im.width // N.get(n, 6)
    f = im.crop((i * w, 0, i * w + w, im.height))
    return f.transpose(FLIP) if flip else f


SIDE_Y, TOP_Y = 390, 104


def room(bg, exit_d, ex, enter_d, en, d=None):
    im = bg.copy()
    for side, tape, i in ((exit_d, "open", ex), (enter_d, "close", en)):
        if side in ("right", "left"):
            f = fr(f"side_{tape}", i, side == "left"); im.alpha_composite(f, (FW - f.width if side == "right" else 0, SIDE_Y))
        elif side == "up":
            f = fr(f"top_{tape}", i); im.alpha_composite(f, ((FW - f.width) // 2, TOP_Y))
        elif side == "down":
            f = fr(f"bottom_{tape}", i); im.alpha_composite(f, ((FW - f.width) // 2, FH - f.height))
    if d is not None:
        if enter_d == "left": im.alpha_composite(fr("dust_v", d), (0, 330))
        if enter_d == "down": im.alpha_composite(fr("dust_h", d), (0, FH - 240))
    return im


def slide(d, t):
    """t 0..1 ruchu; stara sala wyjeżdża, między salami pas muru."""
    e = t * t * (3 - 2 * t)
    im = Image.new("RGBA", (FW, FH), "#0d0c0f")
    if d == "right":
        x = -round(e * (FW + WALL) / 3) * 3
        im.paste(room(old, "right", 5, None, 0), (x, 0)); im.paste(T["wall_v"], (x + FW, 0)); im.paste(room(new, None, 0, "left", 0), (x + FW + WALL, 0))
    else:
        y = round(e * (FH + WALL) / 3) * 3
        im.paste(room(old, "up", 5, None, 0), (0, y)); im.paste(T["wall_h"], (0, y - WALL)); im.paste(room(new, None, 0, "down", 0), (0, y - WALL - FH))
    return im


def play(d):
    back = {"right": "left", "up": "down"}[d]
    out = [room(old, d, 0, None, 0)] * 5 + [room(old, d, i, None, 0) for i in range(1, 6)]
    out += [slide(d, k / 9) for k in range(1, 9)]
    out += [room(new, None, 0, back, i, i) for i in range(6)] + [room(new, None, 0, back, 5, 6)] + [room(new, None, 0, back, 5)] * 6
    return out


if __name__ == "__main__":
    font = ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), 24)
    seq = play("right") + play("up")
    g = [f.convert("RGB").resize((560, 432), Image.LANCZOS) for f in seq]
    g[0].save(W / "podglad.gif", save_all=True, append_images=g[1:], duration=60, loop=0)
    sh = Image.new("RGBA", (2880, 3560), "#1b1a1d"); dr = ImageDraw.Draw(sh)
    t = lambda x, y, s: dr.text((x, y), s, font=font, fill="#d8b5b5")
    y = 10
    for n in ("side_open", "side_close", "top_open", "top_close", "bottom_open", "bottom_close"):
        t(10, y, n); sh.alpha_composite(T[n], (10, y + 30)); y += T[n].height + 40
    x0 = 1500
    t(x0, 10, "dust_v (1/2)"); q = T["dust_v"]; sh.alpha_composite(q.resize((q.width // 2, q.height // 2), Image.NEAREST), (x0, 40))
    pl = Image.new("RGBA", (144, 1440)); pl.paste(T["wall_v_tile"], (0, 0)); pl.paste(T["wall_v"], (0, 180)); pl.paste(T["wall_v_tile"], (0, 1260))
    sh.alpha_composite(pl.crop((0, 0, 144, 840)), (2400, 20)); sh.alpha_composite(pl.crop((0, 600, 144, 1440)), (2600, 20))
    for k, (n, f) in enumerate((("prawo: wsuwanie", slide("right", .5)), ("prawo: krata opada", room(new, None, 0, "left", 2, 2)), ("gora: wsuwanie", slide("up", .5)), ("gora: krata opada", room(new, None, 0, "down", 3, 3)))):
        px, py = 10 + (k % 2) * 1430, y + (k // 2) * 850
        t(px, py, n); sh.paste(f.resize((1050, 810), Image.LANCZOS), (px, py + 30))
    sh.convert("RGB").save(W / "podglad.png")
