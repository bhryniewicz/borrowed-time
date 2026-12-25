"""ui_trap_bars – elementy UI pułapek rysowane piksel po pikselu (bez three.js: przy 12-40 px render nie ma sensu).
Uruchom z katalogu repo: python3 art/v3/three/roj_25_12/ui_trap_bars/pack.py [katalog_podglądu]"""
import json, math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
T = {t["name"]: t["value"] for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"]
     if t["value"].startswith("#")}


def c(name):
    v = T[name]
    return tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def new(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def box(d, x, y, w, h, col):
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=c(col))


def bevel(d, x, y, w, h, top, bottom):
    """1 px: góra i lewa jasna, dół i prawa ciemna (światło z lewej-góry)."""
    box(d, x, y, w, 1, top); box(d, x, y, 1, h, top)
    box(d, x, y + h - 1, w, 1, bottom); box(d, x + w - 1, y, 1, h, bottom)


def rivet(d, x, y, lit="flesh", dark="void"):
    box(d, x, y, 2, 2, "flesh-dark"); box(d, x, y, 1, 1, lit); box(d, x + 1, y + 1, 1, 1, dark)


# --- pasek życia 96x12; studzienka (6,3) 84x6 ---
WX, WY, WW, WH = 6, 3, 84, 6
TICKS = [WX + WW * i // 4 for i in (1, 2, 3)]


def hp_frame():
    im, d = new(96, 12)
    box(d, 0, 0, 96, 12, "void")
    box(d, 1, 1, 94, 10, "flesh-dark")
    bevel(d, 1, 1, 94, 10, "flesh", "ash-light")
    box(d, 5, 2, 86, 8, "void")
    box(d, WX, WY, WW, WH, "void-deep")
    for x in TICKS:
        box(d, x, WY, 1, WH, "panel")
    for x in (2, 92):
        rivet(d, x, 5, "bone", "ash-light")
    return im


def hp_fill(low):
    im, d = new(96, 12)
    hi, mid, lo, tick = ("bone", "alarm", "blood", "scab-dark") if low else ("bone", "bone-shade", "flesh", "flesh-dark")
    box(d, WX, WY, WW, WH, mid)
    box(d, WX, WY, WW, 1, hi)
    box(d, WX, WY + WH - 2, WW, 2, lo)
    if low:  # ukośne pasy: stan niski widać też bez rozróżniania barw
        for x in range(WW):
            for y in range(1, WH):
                if (x + y) % 8 < 3:
                    box(d, WX + x, WY + y, 1, 1, "scab")
    for x in TICKS:
        box(d, x, WY, 1, WH, tick)
    return im


# --- klucz: maska geometryczna + cieniowanie w poprzek trzonka ---
def wrench(im, ox, oy, n, cols):
    hi, mid, lo = cols
    s = math.sqrt(0.5)
    def inside(x, y):
        # u wzdłuż trzonka (do góry w prawo), v w poprzek
        u = ((x - n / 2) - (y - n / 2)) * s; v = ((x - n / 2) + (y - n / 2)) * s
        head = n * 0.36; tail = -n * 0.43
        if math.hypot(u - head, v) < n * 0.255:
            return not (u > head - n * 0.03 and abs(v) < n * 0.105)
        if math.hypot(u - tail, v) < n * 0.165:
            return math.hypot(u - tail, v) > n * 0.065
        return tail < u < head and abs(v) < n * 0.092
    m = {(x, y) for x in range(n) for y in range(n) if inside(x + .5, y + .5)}
    for x, y in m:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if (x + dx, y + dy) not in m:
                    im.putpixel((ox + x + dx, oy + y + dy), c("void"))
    for x, y in m:
        k = hi if (x - 1, y) not in m or (x, y - 1) not in m else lo if (x + 1, y) not in m or (x, y + 1) not in m else mid
        im.putpixel((ox + x, oy + y), c(k))


def repair_btn():
    im, d = new(120, 40)
    # ramka, blik tła, tło, cień tła, klucz, nity
    st = [("flesh", "flesh-dark", "ash-light", "panel", "void-2", ("bone", "bone-shade", "flesh"), "bone"),
          ("bone", "bone-shade", "flesh-dark", "ash-light", "panel", ("bone", "bone", "bone-shade"), "bone"),
          ("ash-light", "panel", "panel", "void-2", "void", ("flesh-dark", "ash-light", "ash-light"), "flesh-dark")]
    for i, (edge, edge2, top, bg, bot, key, riv) in enumerate(st):
        x = i * 40
        box(d, x, 0, 40, 40, "void")
        box(d, x + 1, 1, 38, 38, edge2)
        bevel(d, x + 1, 1, 38, 38, edge, edge2)
        bevel(d, x + 2, 2, 36, 36, edge, edge2)
        box(d, x + 3, 3, 34, 34, "void")
        box(d, x + 4, 4, 32, 32, bg)
        bevel(d, x + 4, 4, 32, 32, top, bot)
        for rx, ry in ((6, 6), (32, 6), (6, 32), (32, 32)):
            rivet(d, x + rx, ry, riv)
        wrench(im, x + 7, 7, 26, key)
    return im


# --- tabliczka kosztu 72x24; gniazdo monety (3,3) 18x18, pole liczby (25,3) 44x18 ---
def cost_tag():
    im, d = new(72, 24)
    box(d, 0, 0, 72, 24, "void")
    box(d, 1, 1, 70, 22, "panel")
    bevel(d, 1, 1, 70, 22, "flesh-dark", "void-2")
    box(d, 1, 1, 70, 1, "flesh")
    for x, w in ((2, 20), (24, 46)):
        box(d, x, 2, w, 20, "void")
        box(d, x + 1, 3, w - 2, 18, "void-deep")
        box(d, x, 21, w, 1, "ash-light")
    # narożniki gniazda: miejsce na monetę widać także, gdy jest puste
    for x, y, sx, sy in ((3, 3, 1, 1), (20, 3, -1, 1), (3, 20, 1, -1), (20, 20, -1, -1)):
        for k in range(3):
            im.putpixel((x + sx * k, y), c("gold-dark")); im.putpixel((x, y + sy * k), c("gold-dark"))
    return im


# --- rodziny 16x16 ---
BOLT = """
.......bvvv...
......bvvvd...
......bvvd....
.....bvvvd....
.....bvvd.....
....bvvvd.....
....bvvvvvvv..
....ddddbvvd..
.......bvvd...
.......bvd....
......bvd.....
......bvd.....
.....bvd......
.....vd.......
"""
GHOST = """
..............
..g........g..
..gg......gg..
...gglgggggd..
...glggggggd..
..gglgggggggd.
..ggoogggoogd.
..ggoogggoogd.
.gggggggggggd.
.gggggoooggggd
gg.gggggggggd.
...ggggggggdd.
...gggdggddgd.
...gg..gd..d..
"""


def stamp(im, ox, px):
    """px: {(x,y): token} w kratce 14x14; obrys 1 px void dookoła."""
    for (x, y) in px:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in px:
                im.putpixel((ox + 1 + x + dx, 1 + y + dy), c("void"))
    for (x, y), t in px.items():
        im.putpixel((ox + 1 + x, 1 + y), c(t))


def art(txt, cols):
    return {(x, y): cols[ch] for y, r in enumerate(txt.strip("\n").split("\n")) for x, ch in enumerate(r[:14]) if ch in cols}


def shade(m, hi, mid, lo):
    return {(x, y): hi if (x - 1, y) not in m and x + y < 13 or (x, y - 1) not in m and x + y < 13
            else lo if (x + 1, y) not in m or (x, y + 1) not in m else mid for x, y in m}


def pips():
    im, _ = new(64, 16)
    gear, wax = set(), set()
    for x in range(14):
        for y in range(14):
            u, v = x - 6.5, y - 6.5
            r = math.hypot(u, v); a, b = (u + v) * .7071, (u - v) * .7071
            if r > 2.2 and (r < 5.1 or min(abs(u), abs(v)) < 1.6 and r < 7.2 or min(abs(a), abs(b)) < 1.3 and r < 6.6):
                gear.add((x, y))
            if r < 6.3 + 0.55 * math.cos(8 * math.atan2(v, u)):
                wax.add((x, y))
    stamp(im, 0, shade(gear, "bone", "flesh", "flesh-dark"))
    stamp(im, 16, art(BOLT, {"b": "bone", "v": "volt", "d": "volt-dark"}))
    stamp(im, 32, art(GHOST, {"g": "grace", "l": "bone", "d": "grace-dark", "o": "void"}))
    s = shade(wax, "alarm", "blood", "scab")
    for y in range(3, 11):
        s[(6, y)] = s[(7, y)] = "bone"
    for x in range(4, 10):
        s[(x, 5)] = s[(x, 6)] = "bone"
    stamp(im, 48, s)
    return im


def preview(out, a):
    floor = Image.open(out.parents[1] / "poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    f = ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), 16)
    coin = Image.open(OUT / "anim_coin_idle.png").convert("RGBA").crop((0, 0, 84, 84)).resize((28, 28), 0)
    coin = coin.crop(coin.getbbox())

    def bar(k, low=False):
        b = a["hp_frame"].copy(); n = "hp_fill_low" if low else "hp_fill"
        r = a[n].crop((0, 0, WX + round(WW * k), 12)); b.alpha_composite(r); return b
    tag = a["cost_tag"].copy(); tag.alpha_composite(coin, (12 - coin.width // 2, 12 - coin.height // 2))
    d = ImageDraw.Draw(tag); d.fontmode = "1"; d.text((47, 12), "45", font=f, fill=c("bone"), anchor="mm")
    W, H = 330, 124
    def sheet(bg):
        s = bg.copy()
        for im, at in ((a["hp_frame"], (6, 6)), (a["hp_fill"], (6, 22)), (a["hp_fill_low"], (6, 38)),
                       (bar(1), (112, 6)), (bar(.6), (112, 22)), (bar(.25, True), (112, 38)), (bar(0), (112, 54)),
                       (a["repair_btn"], (6, 76)), (a["cost_tag"], (136, 76)), (tag, (218, 76)),
                       (a["family_pips"], (136, 104)), (a["family_pips"].crop((0, 0, 64, 16)), (218, 104))):
            s.alpha_composite(im, at)
        return s
    dark = sheet(Image.new("RGBA", (W, H), c("void"))); fl = sheet(floor.crop((700, 640, 700 + W, 640 + H)))
    p = Image.new("RGBA", (W * 4, H * 9 + 20), c("void"))
    p.paste(dark, (0, 0)); p.paste(fl, (W + 10, 0))
    # w miejscu dzisiejszych pasków (te same Maszyny), 1:1
    g = floor.crop((440, 470, 1080, 594))
    for x, k, low in ((455, 1, False), (658, .66, False), (861, 0, False), (1063, .27, True)):
        b = bar(k, low); box(ImageDraw.Draw(g), x - 441, 95, 106, 18, "void-2"); g.alpha_composite(b, (x - 437, 98))
    p.paste(g, (2 * W + 20, 0))
    p.paste(dark.resize((W * 4, H * 4), 0), (0, H + 10)); p.paste(fl.resize((W * 4, H * 4), 0), (0, H * 5 + 20))
    p.convert("RGB").save(out / "podglad.png")


if __name__ == "__main__":
    A = {"hp_frame": hp_frame(), "hp_fill": hp_fill(False), "hp_fill_low": hp_fill(True),
         "repair_btn": repair_btn(), "cost_tag": cost_tag(), "family_pips": pips()}
    ok = {c(n) for n in T}
    for n, im in A.items():
        for _, px in im.getcolors(9999):
            assert px[3] == 0 or px in ok, (n, px)
        im.save(OUT / f"ui_trap_bars_{n}.png"); print(n, im.size)
    if len(sys.argv) > 1:
        preview(Path(sys.argv[1]), A)
