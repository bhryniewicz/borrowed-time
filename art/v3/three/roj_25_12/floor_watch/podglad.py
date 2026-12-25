"""python3 podglad.py <zrzut walki 1920x1080> <podglad.png> – stany x1 i x2 obok dzisiejszych zegarków, makiety."""
import sys

from PIL import Image, ImageDraw, ImageFont

from pack import CX, CYT, DN, OUT, PX, ROOT

A = {n: Image.open(OUT / f"floor_watch_{n}.png") for n in ("frame", "hand", "ring", "drain", "drain_24", "low")}
SIL, TYPE = str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), next((ROOT / "assets/fonts").rglob("SpecialElite*.ttf"), None)
AX, AY, FIELD, D = CX * PX, CYT * PX, (110, 234), DN * PX


def text(im, s, size, x, y, col, font=SIL):
    d = ImageDraw.Draw(im)
    if font == SIL:
        d.fontmode = "1"
    f = ImageFont.truetype(str(font), size)
    b = d.textbbox((0, 0), s, font=f)
    d.text((x - (b[2] - b[0]) // 2 - b[0], y - (b[3] - b[1]) // 2 - b[1]), s, font=f, fill=col)


def state(seg, clock, drain=None, low=None, digits=True):
    """seg = numer pola 0–23 (kąt wskazówki seg*15 stopni); drain / low = klatka taśmy."""
    im = (A["frame"] if low is None else A["low"].crop((low * 220, 0, low * 220 + 220, 260))).copy()
    r = A["ring"].crop((seg * 220, 0, seg * 220 + 220, 260))
    if low is not None:                                     # modulate = Pal.ALARM
        g = [c.point(lambda v, k=k: v * k // 255) for c, k in zip(r.split()[:3], (0xef, 0x1a, 0x1a))]
        r = Image.merge("RGBA", (*g, r.getchannel("A")))
    im.alpha_composite(r)
    if drain is not None:
        im.alpha_composite(A["drain_24"].crop((drain * D, seg * D, drain * D + D, seg * D + D)), (AX - D // 2, AY - D // 2))
    h = Image.new("RGBA", im.size)
    h.paste(A["hand"], (AX - 12, AY - 56))
    im.alpha_composite(h.rotate(-15 * seg, Image.BICUBIC, center=(AX, AY)))
    if digits:
        text(im, clock, 34, *FIELD, "#ef1a1a" if low is not None else "#d8b5b5", TYPE or SIL)
    return im


def today():
    """Dzisiejszy zegarek tarczowy (StayWatch, warstwy assets/ui/clock, pełny)."""
    o = Image.new("RGBA", (320, 320))
    ImageDraw.Draw(o).ellipse((48, 56, 272, 280), fill="#1b1a1d")
    for n in ("dial-a-full", "hand-a", "glass", "case"):
        o.alpha_composite(Image.open(ROOT / f"assets/ui/clock/clock-{n}.png").convert("RGBA"))
    return o


def main():
    src, dst = sys.argv[1:3]
    shot = Image.open(src).convert("RGB")
    st = [("SPOKÓJ", state(0, "15:00")), ("W POŁOWIE", state(11, "8:07")), ("PRZERWA ZJADA", state(11, "8:07", 2)), ("KONIEC", state(22, "0:28", None, 1))]
    o = Image.new("RGB", (1920, 3020), "#1b1a1d")
    o.paste(shot.crop((100, 600, 1400, 900)), (0, 0))
    lab = lambda s, x, y: text(o, s, 16, x, y, "#d8b5b5")
    x = 20
    for n, s in st:
        o.paste(s, (x, 5), s)
        lab(n, x + 110, 280)
        x += 240
    sym = Image.open(ROOT / "assets/ui/reels/sym_hourglass.png").convert("RGBA")
    o.paste(sym, (1010, 90), sym); lab("DZIŚ: BĘBEN", 1052, 280)
    t = today(); o.paste(t, (1330, -20), t); lab("DZIŚ: DRUK PO FALI", 1490, 280)
    p = shot.crop((1560, 600, 1762, 680)); o.paste(p, (1690, 80)); lab("DZIŚ: PANEL", 1790, 280)
    for i, (n, s) in enumerate(st):
        b = s.resize((440, 520), 0); o.paste(b, (i * 460 + 20, 300), b)
    y = 830
    for n, w, h in (("ring", 220, 260), ("drain", 192, 192), ("low", 220, 260)):
        im = A[n]
        if n == "ring":
            im = im.resize((im.width * 3 // 8 - im.width * 3 // 8 % 24, 260 * 3 // 8), 0).crop((0, 0, 1920, 97))
        o.paste(im, (0, y), im); y += im.height + 5
    y = 1400 - 0
    a = shot.copy()                                          # A: tam, gdzie dziś czas (tabliczka panelu), wszystko x1 = polowa rozmiaru
    a.paste(a.crop((1586, 622, 1592, 662)).resize((140, 40)), (1592, 622))      # stare cyfry wytarte
    s = state(3, "", 2, digits=False).resize((110, 130), 0)
    text(s, "13:07", 16, 55, 117, "#f3d8d8")
    a.paste(s, (1660 - 55, 560), s)
    b = shot.copy()                                          # B: pełny, na łańcuchu z belki, przy panelu; tabliczka panelu bez zmian
    s = state(3, "13:07", 2)
    for k in range(3):
        c = A["frame"].crop((98, 0, 122, 24)); b.paste(c, (1290 - 12, 72 - 24 * k - 24), c)
    b.paste(s, (1290 - 110, 72), s)
    for i, (n, im) in enumerate((("A: W MIEJSCU TABLICZKI, 110×130", a), ("B: 220×260 NA ŁAŃCUCHU PRZY PANELU", b))):
        o.paste(im.crop((960, 0, 1920, 1080)), (i * 960, 1420)); lab(n, i * 960 + 480, 1404)
    o.paste(b.resize((960, 540)), (0, 2500 - 20))
    z = a.crop((1500, 540, 1820, 700)).resize((960, 480), 0); o.paste(z, (960, 2510))
    o.save(dst)


if __name__ == "__main__":
    main()
