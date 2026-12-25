"""Podgląd: taśmy na tle `void`, na automacie i posadzce z kadru gry (1:1), zbliżenie ×3 i GIF ×1.
python3 podglad.py <katalog roboczy>"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
SRC = ROOT / "assets/sprites/v3/roj"
FRAME = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png")
SPEC = {"slash": (600, 84, 8), "flood": (420, 328, 10), "burst": (200, 200, 8), "rain": (240, 320, 8)}
WIN = (1516, 245, 1808, 570)                              # okno bębnów w kadrze
VOID = (0x1b, 0x1a, 0x1d, 255)
out = Path(sys.argv[1])
fr = {}
for k, (w, h, n) in SPEC.items():
    t = Image.open(SRC / f"fx_coin_line_{k}.png").convert("RGBA")
    fr[k] = [t.crop((i * w, 0, i * w + w, h)) for i in range(n)]
game = Image.open(FRAME).convert("RGBA")
cx, cy = (WIN[0] + WIN[2]) // 2, (WIN[1] + WIN[3]) // 2


def on_reel(k, i, at=(cx, cy), clip=False):
    g = game.copy()
    f = fr[k][i]
    x, y = at[0] - f.width // 2, at[1] - f.height // 2
    if clip:                                              # gra przycina zasypanie do okna
        f = f.crop((WIN[0] - x, max(0, WIN[1] - y), WIN[2] - x, WIN[3] - y))
        x, y = WIN[0], max(y, WIN[1])
    g.alpha_composite(f, (x, y), (0, 0, min(f.width, g.width - x), f.height))
    return g.crop((1405, 190, 1915, 600))


def on_floor(k, i):
    g = game.crop((700, 560, 1100, 900))
    f = fr[k][i]
    g.alpha_composite(f, (200 - f.width // 2, 170 - f.height // 2))
    return g


W = 2100
sheet = Image.new("RGBA", (W, 5200), VOID)
y = 0
for k, c in (("slash", 3), ("flood", 5), ("burst", 8), ("rain", 8)):
    w, h, n = SPEC[k]
    for i, f in enumerate(fr[k]):
        sheet.alpha_composite(f, (i % c * (w + 4), y + i // c * (h + 4)))
    y += -(-n // c) * (h + 4) + 10
row = [on_reel("slash", 2), on_reel("slash", 4), on_reel("flood", 3, clip=True), on_reel("flood", 9, clip=True)]
row2 = [on_reel("burst", 2), on_reel("rain", 0), on_floor("burst", 3), on_floor("rain", 3)]
for r in (row, row2):
    for i, im in enumerate(r):
        sheet.paste(im, (i * 520, y))
    y += 420
x = 0
for k, i, box in (("slash", 3, (300, 0, 520, 84)), ("burst", 3, (0, 0, 200, 200)), ("flood", 6, (120, 60, 330, 260))):
    c = fr[k][i].crop(box)
    c = c.resize((c.width * 3, c.height * 3), Image.NEAREST)
    sheet.alpha_composite(c, (x, y)); x += c.width + 20
y += 610
sheet.crop((0, 0, W, y)).convert("RGB").save(out / "podglad.png")
seq = []                                                  # GIF: cztery efekty obok siebie, 12 kl./s
for t in range(24):
    g = Image.new("RGB", (1040, 830), VOID[:3])
    k = lambda n, hold: min(t % (n + hold), n - 1)
    hide = t % 12 >= 8
    g.paste((on_reel("slash", t % 12) if not hide else game.crop((1405, 190, 1915, 600))).convert("RGB"), (0, 0))
    g.paste(on_reel("flood", k(10, 2), clip=True).convert("RGB"), (520, 0))
    g.paste((on_reel("burst", t % 12) if not hide else game.crop((1405, 190, 1915, 600))).convert("RGB"), (0, 415))
    g.paste(on_reel("rain", t % 8).convert("RGB"), (520, 415))
    seq.append(g.quantize(128, dither=Image.Dither.NONE) if not seq else g.quantize(palette=seq[0], dither=Image.Dither.NONE))
seq[0].save(out / "podglad.gif", save_all=True, append_images=seq[1:], duration=80, loop=0)
