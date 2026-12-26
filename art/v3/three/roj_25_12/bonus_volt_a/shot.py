#!/usr/bin/env python3
"""podglad.png: panel z prawdziwej gry obok obudowy bonusu (beben i zegar ze zrzutu) + 4 klatki przemiany."""
import sys, os
import numpy as np
from PIL import Image
W = sys.argv[1]; G = os.path.dirname(W.rstrip("/"))
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../../..")); R = REPO + "/assets/sprites/v3/roj/bonus_volt_a_"
norm = Image.open(G + "/stan_zwykly.png").convert("RGBA").crop((1401, 0, 1920, 1080)); bon = Image.open(G + "/stan_bonus.png").convert("RGBA").crop((1401, 0, 1920, 1080))
op = lambda n: Image.open(R + n + ".png").convert("RGBA")
def digits(p, src, y0=616):                                        # cyfry zegara i przycisk menu ze zrzutu
    a = np.array(src); m = np.zeros(a.shape[:2], bool); m[618:664, 200:320] = a[618:664, 200:320, :3].max(-1) > 90
    yy, xx = np.mgrid[:1080, :519]; m |= (xx - 487) ** 2 + (yy - 33) ** 2 < 21 ** 2
    q = np.array(p); q[m] = a[m]; return Image.fromarray(q)
def bonus(k=0, lever=True):
    p = Image.new("RGBA", (519, 1080)); p.alpha_composite(op("frame")); p.alpha_composite(op("bottom"), (0, 956)); p.alpha_composite(op("wall"), (0, 694))
    d = np.array(bon.crop((97, 228, 432, 582))).astype(int); m = np.ones(d.shape[:2], bool)
    red = d[..., 0] > d[..., 2] * 1.25 + 6; m[:25] &= ~red[:25]; m[-25:] &= ~red[-25:]; m[:, :9] = m[:, :9] & ~red[:, :9]; m[:, 315:] &= ~red[:, 315:]
    m[:155, 324:] = False; m[200:, 324:] = False
    d[300:354, 8:60] = d[300:354, 264:316][:, ::-1]                # kursor ze zrzutu -> lustro prawego rogu
    p.paste(Image.fromarray(d.astype(np.uint8)), (97, 228), Image.fromarray((m * 255).astype(np.uint8)))
    p.alpha_composite(op("lever"), (453, 421)); p.alpha_composite(op("lever_knob"), (470, 387))
    i = op("idle"); w = i.width // 8; p.alpha_composite(i.crop((k * w, 0, k * w + w, i.height)), (44, 0))
    g = op("knob_glow"); p.alpha_composite(g.crop((k * 108, 0, k * 108 + 108, 108)), (438, 355)) if p.width >= 546 else p.alpha_composite(g.crop((k * 108, 0, k * 108 + 81, 108)), (438, 355))
    return digits(p, bon)
def morph(k):
    p = norm.copy(); t = op("morph"); f = t.crop((k * 519, 0, k * 519 + 519, 956)); p.alpha_composite(f)
    for n, xy in (("v6/side-panel-lever", (453, 421)), ("v6/side-panel-lever-knob", (470, 387))): p.alpha_composite(Image.open(REPO + "/assets/ui/side_panel/" + n + ".png").convert("RGBA"), xy)
    return digits(p, norm)
if __name__ == "__main__":
    ks = [int(v) for v in sys.argv[2].split(",")] if len(sys.argv) > 2 else [3, 6, 9, 10]
    big = Image.new("RGBA", (519 * 6 + 50, 1080), (0, 0, 0, 255))
    for i, p in enumerate([norm, bonus(1)] + [morph(k) for k in ks]): big.paste(p, (i * 529, 0))
    big.save(W + "/podglad.png"); bonus(0).save(W + "/bonus_0.png"); bonus(1).save(W + "/bonus_1.png")
    seq = [norm] * 4 + [morph(k) for k in range(14)] + [bonus(k) for k in range(8)] * 2
    seq = [q.convert("RGB").crop((0, 0, 519, 700)) for q in seq]
    seq[0].save(W + "/podglad.gif", save_all=True, append_images=seq[1:], duration=80, loop=0)
    game = Image.open(G + "/stan_bonus.png").convert("RGBA"); game.paste(bonus(1), (1401, 0)); game.save(W + "/w_grze.png")
