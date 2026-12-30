"""Symbol jackpota na wielki bęben: zamknięty sejf Szefa (ten sam co w pokazie) w stylu pozostałych symboli – piksele, płaskie tony, obrys.
python3 -B sym.py → assets/ui/reels/drum/sym_jackpot.png (129×93). Rysowany ×8, potem środek komórki – ostre krawędzie bez szumu."""
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
W, H, S = 129, 93, 8
INK, S0, S1, S2, S3 = "#1b1a1d", "#353441", "#4b4a5a", "#74778a", "#a9adb8"
G0, G1, G2 = "#7f5f30", "#a37f41", "#c79f52"
G3, R0, R1, R2 = "#ddbc95", "#6e1719", "#ac1717", "#ef1a1a"
im = Image.new("RGBA", (W * S, H * S))
d = ImageDraw.Draw(im)


def box(x0, y0, x1, y1, c, r=0):
    d.rounded_rectangle((x0 * S, y0 * S, x1 * S - 1, y1 * S - 1), r * S, fill=c)


def disc(x, y, r, c):
    d.ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), fill=c)


def bar(x0, y0, x1, y1, w, c):
    d.line((x0 * S, y0 * S, x1 * S, y1 * S), fill=c, width=round(w * S))


# korpus: obrys, bok w cieniu, przód; światło z lewej-góry
box(16, 0, 113, 87, INK, 5)
for x in (24, 86):
    box(x, 84, x + 19, 93, INK, 1)
    box(x + 1, 85, x + 18, 92, S0, 1)
box(17, 1, 112, 86, S0, 4)
box(17, 1, 109, 83, S2, 4)
box(19, 1, 107, 3, S3, 1)
box(17, 5, 19, 79, S3)
box(20, 80, 109, 83, S1, 2)
# tabliczka firmy
box(40, 5, 89, 15, INK, 1)
box(41, 6, 88, 14, G1)
box(42, 7, 87, 13, R0)
for i, w in enumerate((3, 4, 4, 3, 4, 2, 3, 0, 2, 4, 3)):
    if w:
        box(46 + i * 3.5, 8.6, 46 + i * 3.5 + 2, 11.6, G3)
# drzwi z mosiężną ramką
box(28, 18, 98, 81, INK, 3)
box(29, 19, 97, 80, S1, 2)
box(29, 19, 95, 21, S3, 1)
box(29, 20, 31, 77, S2, 1)
box(94, 24, 97, 80, S0, 1)
box(31, 77, 97, 80, S0, 1)
box(33, 23, 93, 76, G1, 1)
box(33, 23, 93, 24, G2)
box(34, 24, 92, 75, S0, 1)
box(35, 25, 92, 75, S1, 1)
# zawiasy i rygle
for y in (25, 60):
    box(23, y, 30, y + 14, INK, 1)
    box(24, y + 1, 29, y + 13, G1, 1)
    box(24, y + 1, 26, y + 12, G2, 1)
for y in (27, 45, 63):
    box(95, y + 1, 120, y + 9, INK, 1)
    box(96, y + 2, 119, y + 8, S2, 1)
    box(96, y + 2, 119, y + 4, S3)
    box(86, y - 1, 99, y + 11, INK, 1)
    box(87, y, 98, y + 10, G1, 1)
    box(87, y, 97, y + 2, G2)
    box(105, y - 1, 113, y + 11, INK, 1)
    box(106, y, 112, y + 10, S0)
# tarcza i koło
cx, cy = 61, 50
disc(cx, cy, 25.5, INK)
disc(cx, cy, 24.5, S2)
disc(cx - 1, cy - 1, 23, S3)
disc(cx, cy, 22, INK)
for i in range(24):
    a = i / 24 * math.tau
    bar(cx + 20.8 * math.cos(a), cy + 20.8 * math.sin(a), cx + (17.5 if i % 6 else 16) * math.cos(a), cy + (17.5 if i % 6 else 16) * math.sin(a), 1.1, "#d8b5b5")
arms = [(cx + 20 * math.cos(a), cy + 20 * math.sin(a)) for a in (-math.pi / 2 + k * math.tau / 5 for k in range(5))]
for (x, y) in arms:
    bar(cx, cy, x, y, 5.6, INK)
    disc(x, y, 4.6, INK)
disc(cx, cy, 16, INK)
disc(cx, cy, 15, G0)
disc(cx - 0.6, cy - 0.8, 14.2, G2)
disc(cx, cy, 11.4, INK)
disc(cx, cy, 10.4, S0)
for k, (x, y) in enumerate(arms):
    bar(cx, cy, x, y, 3.6, G1)
    disc(x, y, 3.6, G0 if k else R0)
    disc(x - 0.7, y - 0.7, 2.7, G2 if k else R2)
    disc(x - 1.4, y - 1.4, 0.9, G3)
disc(cx, cy, 6, INK)
disc(cx, cy, 5, G0)
disc(cx - 0.6, cy - 0.6, 4, G2)
disc(cx - 1.6, cy - 1.6, 1.4, G3)
for x in (22.5, 105.5):
    for y in (9.5, 79):
        disc(x, y, 2.2, INK)
        disc(x, y, 1.4, S3)
out = im.resize((W, H), Image.BOX)
px, src = out.load(), im.load()
for y in range(H):
    for x in range(W):
        px[x, y] = src[x * S + S // 2, y * S + S // 2]
if __name__ == "__main__":
    out.save(ROOT / "assets/ui/reels/drum/sym_jackpot.png", optimize=True)
