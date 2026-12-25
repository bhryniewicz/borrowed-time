"""python3 podglad.py <katalog> – podglad.png i podglad.gif obok monety i dzisiejszych ikon."""
import sys
from pathlib import Path
from PIL import Image

R = Path(__file__).resolve().parents[5]
P, A = Path(sys.argv[1]), R / "assets/sprites/v3/roj"
o = lambda f: Image.open(f).convert("RGBA")
z = lambda i, k: i.resize((round(i.width * k), round(i.height * k)), Image.NEAREST)
st = lambda n: o(A / f"steam_set_{n}.png")
floor = o("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").crop((420, 560, 1420, 820))
BG = (27, 26, 29, 255)
T = [434, 9, 14, 7, 9, 11, 8, 10, 150] + [6] * 8
idle = [st("idle").crop((84 * i, 0, 84 * i + 84, 84)) for i in range(17)]
vent = [st("vent").crop((160 * i, 0, 160 * i + 160, 160)) for i in range(6)]


def gauge(p):
    """Wskazówka: oś (16, 66) w PNG na osi tarczy (80, 72); kąt -135..135."""
    g, n = st("gauge_frame"), st("gauge_needle")
    c = Image.new("RGBA", g.size)
    c.alpha_composite(n, (80 - 16, 72 - 66))
    g.alpha_composite(c.rotate(-(-135 + 270 * p), Image.NEAREST, center=(80, 72)))
    return g


g = Image.new("RGBA", (1440, 1560), BG)
x = 0
ui = R / "assets/ui/reels"
for i in [st("sym")] + [o(ui / f"sym_{n}.png") for n in ("coin", "soul", "hourglass", "bolt")]:
    g.alpha_composite(i, (x // 3, 0)); g.alpha_composite(z(i, 3), (x, 90)); x += 260
sp = R / "assets/sprites/v3"
x = 0
for a, b in [(st("icon"), 48), (o(sp / "cellar/icon_coin.png"), 40), (o(sp / "cellar/icon_soul.png"), 32), (st("icon_none"), 48), (o(sp / "resources/soulNone.png"), 32)]:
    g.alpha_composite(a, (x // 3, 360)); g.alpha_composite(z(a, 144 / a.width), (x, 430)); x += 160
for a in [st("icon_s"), z(o(sp / "cellar/icon_coin_s.png"), 2), z(o(sp / "cellar/icon_soul_s.png"), 2)]:
    g.alpha_composite(a, (x // 3 + 60, 360)); g.alpha_composite(z(a, 5), (x, 440)); x += 140
for i, f in enumerate(idle):
    g.alpha_composite(f, (i * 84, 590))
for i, p in enumerate((0, .5, .95)):
    g.alpha_composite(gauge(p), (i * 165, 690))
g.alpha_composite(z(gauge(.72), 3), (0, 860)); g.alpha_composite(st("gauge_frame"), (500, 690)); g.alpha_composite(st("gauge_needle"), (670, 700))
for i, f in enumerate(vent):
    g.alpha_composite(f, (500 + (i % 3) * 165, 860 + i // 3 * 165))
g.alpha_composite(z(vent[2], 2.5), (1020, 830))
g.alpha_composite(floor, (440, 1280))
for i, f in enumerate([gauge(.9), vent[1], vent[4], z(st("sym"), 1), st("icon")]):
    g.alpha_composite(f, (450 + i * 170, 1330))
g.convert("RGB").save(P / "podglad.png")

seq = []
for t in range(48):                                      # 12 kl./s; symbol: skrócony postój
    c = Image.new("RGBA", (600, 340), BG)
    k = 0 if t < 10 else (t - 10) // 2 + 1 if t < 26 else 8 if t < 30 else min(16, 9 + (t - 30) // 2) if t < 46 else 0
    c.alpha_composite(z(idle[k], 2), (0, 90)); 
    c.alpha_composite(floor.crop((0, 0, 420, 260)), (180, 40))
    c.alpha_composite(gauge(min(.97, t / 30) + (.012 if t > 30 and t % 2 else 0)), (200, 90))
    if t >= 24:
        c.alpha_composite(vent[t % 6], (390, 90))
    seq.append(c.convert("RGB"))
seq[0].save(P / "podglad.gif", save_all=True, append_images=seq[1:], duration=83, loop=0)
