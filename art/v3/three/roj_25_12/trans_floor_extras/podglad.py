"""python3 podglad.py <katalog> – podglad.png (taśmy) i podglad.gif (złożony zjazd; szyb i kabina innych agentów, jeśli już są)."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

R = Path(__file__).resolve().parents[5]
P, A = Path(sys.argv[1]), R / "assets/sprites/v3/roj"
BG = (27, 26, 29, 255)


def im(n):
    return Image.open(A / f"{n}.png").convert("RGBA")


def tape(n, k):
    a = im("trans_floor_extras_" + n)
    w = a.width // k
    return [a.crop((i * w, 0, i * w + w, a.height)) for i in range(k)]


def put(c, a, x, y):
    c.alpha_composite(a.crop((max(0, -x), max(0, -y), a.width, a.height)), (max(0, x), max(0, y))) if x < c.width and y < c.height and x > -a.width and y > -a.height else None


mist, ga, gb, sp, st, od = im("trans_floor_extras_mist"), tape("ghost_a", 8), tape("ghost_b", 8), tape("sparks", 8), tape("steam", 10), tape("order", 10)
flip = lambda a: a.transpose(Image.FLIP_LEFT_RIGHT)


z = lambda a, k=3: a.resize((a.width * k, a.height * k), Image.NEAREST)
shaft = im("trans_floor_shaft_wall").crop((260, 0, 1661, 1080))
room = im("bg3d_b_pix").resize((1548, 1080)).crop((0, 0, 1401, 1080))
cb = im("trans_floor_cabin")
CX, RAIL_L, RAIL_R = 105, 348, 1050                                  # układ kabiny z trans_floor_cabin/preview.py


def cabin(c, f, s=0):
    q = Image.new("RGBA", (467, 360))
    if (A / "trans_floor_cabin_rail.png").exists():
        rl = im("trans_floor_cabin_rail").crop((0, 0, 14, 60))
        for x in (CX + 4, CX + 238):
            for k in range(7):
                put(q, rl, x, k * 60 - int(s / 3) % 60)
    q.alpha_composite(im("trans_floor_cabin_back").crop((0, 0, 176, 192)), (CX + 40, 92))
    q.alpha_composite(cb.crop((f * 256, 0, f * 256 + 256, 360)), (CX, 0))
    for n, w, x, y in (("dial", 132, 62, 14), ("needle", 132, 62, 14), ("plate", 204, 26, 288)):
        q.alpha_composite(im("trans_floor_cabin_" + n).crop((0, 0, w, 999)).crop((0, 0, w, im("trans_floor_cabin_" + n).height)), (CX + x, y))
    put(c, z(q), 0, 0)


g = Image.new("RGBA", (1620, 2090), BG)
put(g, shaft.crop((0, 300, 1401, 1020)), 0, 0)
for i in range(8):
    put(g, ga[i], i * 196, 10); put(g, gb[i], i * 196 + 30, 380); put(g, sp[i], i * 196, 640)
for i in range(10):
    put(g, st[i].resize((320, 216), 0), (i % 5) * 322, 1010 + i // 5 * 216)
    put(g, od[i].resize((160, 210), 1), i * 161, 1450)
put(g, mist.resize((702, 540), 0), 0, 1680); put(g, od[9], 720, 1665); put(g, od[6], 1050, 1665); put(g, od[1], 1330, 1665)
g.convert("RGB").save(P / "podglad.png")

FPS, seq, key = 20, [], {}
for n in range(int(4.2 * FPS)):
    t = n / FPS
    if t < 2.0:                                                      # 0-0,3 krata, zjazd do 1,6, hamowanie 1,6-1,9
        m = max(0, t - .3)
        s = 1500 * (m if m < 1.3 else 1.3 + (m - 1.3) - (m - 1.3) ** 2 / .6 if m < 1.6 else 1.45)
        c = Image.new("RGBA", (1401, 1080), BG)
        for a, v in ((shaft, 1), (mist, 1.35)):
            y = -int(s * v) % 1080
            put(c, a, 0, y); put(c, a, 0, y - 1080)
        k = int(t * 12) % 8
        for x, t0, a, v in ((60, .35, ga, 1500), (1140, .6, ga, 1650), (190, .95, gb, 1900), (1260, 1.1, gb, 1800), (30, 1.25, gb, 1700)):
            q = a[(k + int(x)) % 8]
            put(c, flip(q) if x > 700 else q, x, int(1080 - (t - t0) * v)) if t >= t0 else None
        cabin(c, min(8, int(t * 27)) if t < .3 else 9 + int(t * 12) % 6, s)
        if .4 < t < 1.9:                                             # styk w klatce: (36, 312); snop na zewnątrz kabiny
            q = sp[int(t * 16) % 8]
            put(c, flip(q), RAIL_L - 144, 742 - 312); put(c, q, RAIL_R - 36, 742 - 312)
    else:
        c = room.copy()
    if 1.55 <= t < 1.55 + 10 / 14:                                   # dysza w klatce: (44, 254)
        q = st[int((t - 1.55) * 14)]
        put(c, flip(q), RAIL_L - 436, 1010 - 254); put(c, q, RAIL_R - 44, 1010 - 254)
    if t >= 2.2:                                                     # kartka: wsuwa się 0,33 s, potem przybicie
        u = t - 2.2
        e = 1 - (1 - min(1, u / .33)) ** 3
        put(c, od[min(9, int(u * 12))], int(1401 - 380 * e), 330)
    if n in (14, 26, 34, 58):
        key[n] = c.convert("RGB").resize((1050, 810), Image.LANCZOS)
    seq.append(c.convert("RGB").resize((700, 540), Image.NEAREST).quantize(96, dither=0))
seq[0].save(P / "podglad.gif", save_all=True, append_images=seq[1:], duration=1000 // FPS, loop=0)
k = Image.new("RGB", (2100, 1620))
for i, a in enumerate(key.values()):
    k.paste(a, (i % 2 * 1050, i // 2 * 810))
k.save(P / "kadry.png")
