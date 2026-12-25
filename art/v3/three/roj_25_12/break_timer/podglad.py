"""python3 podglad.py <zrzut walki> <zrzut przerwy> <podglad.png> – stany x1, x2 i dwie makiety 1920x1080."""
import sys

from PIL import Image, ImageDraw, ImageFont

from pack import CX, CYT, OUT, PX, ROOT, SHAKE

A = {n: Image.open(OUT / f"break_timer_{n}.png") for n in ("frame", "hand", "fill", "unlimited", "alarm")}
FONT = str(ROOT / "assets/fonts/BTSilkscreenPL.ttf")
AX, AY = CX * PX, CYT * PX


def text(im, s, size, x, y, col):
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    f = ImageFont.truetype(FONT, size)
    rows = s.split("\n")
    for i, r in enumerate(rows):
        b = d.textbbox((0, 0), r, font=f)
        h = b[3] - b[1]
        d.text((x - (b[2] - b[0]) // 2 - b[0], y - h // 2 - b[1] + int((i - (len(rows) - 1) / 2) * (h + 6))), r, font=f, fill=col)


def state(t, total=15):
    """t = sekundy do końca; None = bez limitu."""
    if t is None:
        im = A["unlimited"].copy()
        text(im, "CZEKA\nNA ROZKAZ", 16, 100, 172, "#f3d8d8")
        return im
    k, dx, dy = None, 0, 0
    if t <= 3:
        k = int(t * 2) % 6
        dx, dy = SHAKE[k][0] * PX, SHAKE[k][1] * PX
    im = (A["frame"] if k is None else A["alarm"].crop((k * 200, 0, k * 200 + 200, 200))).copy()
    f = round((1 - t / total) * 15)
    im.alpha_composite(A["fill"].crop((f * 200, 0, f * 200 + 200, 200)), (max(dx, 0), max(dy, 0)), (max(-dx, 0), max(-dy, 0)))
    h = Image.new("RGBA", (200, 200))
    h.paste(A["hand"], (AX - 12 + dx, AY - 48 + dy))
    im.alpha_composite(h.rotate(-360 * (1 - t / total), Image.BICUBIC, center=(AX + dx, AY + dy)))
    text(im, str(int(t)), 32, 100 + dx, 171 + dy, "#f3d8d8")
    return im


def main():
    walka, przerwa, dst = sys.argv[1:4]
    st = [state(15), state(10), state(5), state(2.6), state(None)]
    W = 1920
    sheet = Image.new("RGB", (W * 1, 220 + 420 + 190 + 1080 * 2 + 40), "#1b1a1d")
    floor = Image.open(przerwa).convert("RGB").crop((300, 600, 1380, 800))
    sheet.paste(floor, (0, 10))
    for i, s in enumerate(st):
        sheet.paste(s, (i * 210 + 10, 10), s)
    sheet.paste(A["frame"], (1130, 10), A["frame"])
    sheet.paste(A["hand"], (1370, 40), A["hand"])
    sheet.paste(A["unlimited"], (1430, 10), A["unlimited"])
    for i, s in enumerate((st[1], st[3], st[4])):
        b = s.resize((400, 400), Image.NEAREST)
        sheet.paste(b, (i * 420 + 10, 230), b)
    b = A["frame"].resize((400, 400), Image.NEAREST)
    sheet.paste(b, (1280, 230), b)
    f = A["fill"].resize((1600, 100), Image.NEAREST)
    sheet.paste(Image.new("RGB", (1600, 100), "#b18b8b"), (0, 650))
    sheet.paste(f, (0, 650), f)
    al = A["alarm"].resize((600, 100), Image.NEAREST)
    sheet.paste(al, (0, 755), al)
    y = 870
    for src, pos, s in ((przerwa, (1660 - 100, 2), st[1]), (przerwa, (702 - 100, 46), st[1])):
        g = Image.open(src).convert("RGB")
        g.paste(s, pos, s)
        sheet.paste(g, (0, y))
        y += 1100
    sheet.save(dst)


if __name__ == "__main__":
    main()
