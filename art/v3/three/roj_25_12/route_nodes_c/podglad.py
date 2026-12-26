#!/usr/bin/env python3
"""python3 podglad.py <zrzut gry> <wynik.png> – pasek 8 węzłów 1:1 na zrzucie, zbliżenie ×2, tabela stanów, 12 węzłów."""
import sys
from pathlib import Path

from PIL import Image

R = Path(__file__).resolve().parents[5]
O = R / "assets/sprites/v3/roj"
g = lambda n: Image.open(O / f"route_nodes_c_{n}.png").convert("RGBA")


def bar(nodes):
    """Skład w pikselach źródła (×2). nodes = [(kind, state)]."""
    ims = [g("cap_l")]
    here = None
    for i, (k, s) in enumerate(nodes):
        if i:
            ims.append(g("link_done" if nodes[i - 1][1] == "done" else "link"))
        if s == "current":
            here = sum(m.width for m in ims)
        ims.append(g(f"{k}_{s}"))
        if s == "current":
            here += ims[-1].width // 2
    ims.append(g("cap_r"))
    o = Image.new("RGBA", (sum(m.width for m in ims), 184))
    x = 0
    for m in ims:
        o.alpha_composite(m, (x, 0))
        x += m.width
    if here:
        h = g("here")
        o.alpha_composite(h, (here - h.width // 2, 136))
    return o


half = lambda m: m.resize((m.width // 2, m.height // 2), Image.BOX)       # to samo, co filtr liniowy w skali 0,5
A = [("battle", "done"), ("battle", "done"), ("battle", "done"), ("battle", "current"), ("shop", "next"), ("mini_boss", "locked"), ("battle", "locked"), ("boss", "locked")]
B = [(k, "done") for k in ("battle", "battle", "event", "battle", "mini_boss", "battle", "battle")] + [("shop", "current"), ("battle", "next"), ("event", "locked"), ("mini_boss", "locked"), ("boss", "locked")]
shot = Image.open(sys.argv[1]).convert("RGBA")
a = half(bar(A))
shot.alpha_composite(a, ((1400 - a.width) // 2, 6))
top = shot.crop((0, 0, 1920, 470))
W = 1920
o = Image.new("RGBA", (W, 470 + 200 + 110 + 600), (36, 35, 42, 255))
o.paste(top, (0, 0))
o.alpha_composite(bar(A), (20, 480))
b = half(bar(B))
print("8 węzłów:", a.size, " 12 węzłów:", b.size)
o.alpha_composite(b, (20, 676))
y = 786
for r, k in enumerate(("battle", "mini_boss", "shop", "event")):
    for c, s in enumerate(("done", "current", "next", "locked")):
        m = g(f"{k}_{s}")
        o.alpha_composite(m, (20 + c * 160 + (r % 2) * 680, y + (r // 2) * 190))
for c, s in enumerate(("done", "current", "next", "locked")):
    o.alpha_composite(g(f"boss_{s}"), (20 + c * 190, y + 390))
x = 800
for n in ("cap_l", "link", "link_done", "cap_r", "here"):
    m = g(n); o.alpha_composite(m, (x, y + 390)); x += m.width + 16
x = 1400
for t in ("tab-machines", "tab-shop", "tab-shop-lit", "tab-alembic"):    # wzorzec: ikony zakładek ×2
    m = Image.open(R / f"assets/ui/side_panel/v6/tabs/{t}.png").convert("RGBA")
    m = m.resize((m.width * 2, m.height * 2), Image.NEAREST); o.alpha_composite(m, (x, y)); x += 126
x = 1400
for s in ("done", "current", "next", "locked"):
    for i, k in enumerate(("battle", "mini_boss", "shop", "event", "boss")):
        o.alpha_composite(half(g(f"{k}_{s}")), (x + i * 78, y + 160 + 92 * ("done", "current", "next", "locked").index(s)))
o.convert("RGB").save(sys.argv[2])
