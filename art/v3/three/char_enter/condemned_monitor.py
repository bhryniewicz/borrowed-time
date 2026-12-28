#!/usr/bin/env python3
"""Zmiana bohatera, Pracownik (29.12.2026): cały kadr to ekran starego monitora biurowego – szum, start systemu firmy,
okno logowania z paskiem, rozbłysk; postać pojawia się W ekranie (linie, zakłócenia), po czym obudowa odjeżdża za kadr
i zostaje ilustracja. Bez three.js: podmalówka w numpy, potem kładzione pociągnięcia pędzla (`dabs`).

    python3 condemned_monitor.py DIR [--frames=0,8,20] [--bg=nowa.png]   → DIR/f_00.npz … (i podgląd DIR/pv_00.png)
    python3 condemned_monitor.py DIR --pack                              → taśmy w assets/anim/char_enter_3d/

Starej ilustracji nie ma od klatki 0 (maska R = 0 zawsze), nowa (maska G) dopiero po HIT. N = `frames`, HIT =
`hit_frame` we wpisie char_enter_3d_condemned w data/assets.json – stamtąd gra bierze długość. Układ danych jak w
pack.py. Napis na ekranie to nazwa firmy (jednakowa w EN i PL), reszta „tekstu” to nieczytelne maźnięcia."""
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

N, HIT, COLS, W, H = 66, 40, 7, 960, 540
FONT = Path(__file__).resolve().parents[4] / "assets/fonts/BTSilkscreenPL.ttf"
CX, CY = 600, 232                       # środek okna logowania – tam, gdzie za chwilę stanie postać (karta zasłania lewą stronę)
# barwy z ilustracji postaci (fiolety, przygaszona czerwień) i kości
INK, GLASS, VIOLET, MIST = (13, 11, 18), (30, 25, 38), (62, 50, 74), (92, 77, 104)
PLATE, LIGHT, RED = (50, 41, 60), (188, 164, 168), (112, 28, 40)
BOIL = 3                                # co tyle klatek pędzel kładzie plamy od nowa
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


@lru_cache(64)
def noise(ch, cw, seed):
    """Szum o komórce ch × cw px, ok. −2…2."""
    g = np.random.default_rng(seed).standard_normal((H // ch + 3, W // cw + 3)).astype(np.float32)
    n = cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC)
    return n / n.std()


def blur(a, s):
    return cv2.GaussianBlur(a, (0, 0), s, borderType=cv2.BORDER_REPLICATE)


# --- pędzel ---

@lru_cache(512)
def stamp(length, width, turn, kind):
    """Pociągnięcie: elipsa z włosiem wzdłuż i postrzępionym końcem, 0…1."""
    r = int(length / 2 + 3)
    y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    a = turn * np.pi / 16
    u, v = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a)
    g = np.random.default_rng(kind)
    hair = np.interp(v, np.linspace(-width, width, 13), g.uniform(0.45, 1.0, 13))
    end = np.interp(v, np.linspace(-width, width, 9), g.uniform(0.7, 1.05, 9))
    d = np.hypot(u / (length / 2 * end), v / (width / 2))
    return (np.clip((1.12 - d) * 3.2, 0, 1) * hair).astype(np.float32)


def dabs(src, seed, fine=False):
    """Obraz (H, W, 4: RGB + widoczność nowej ilustracji) namalowany od dużych plam do małych pociągnięć."""
    rng = np.random.default_rng(1000 + seed)
    out = blur(src, 9)
    lum = src[..., :3].mean(2) + src[..., 3] * 60
    for length, width, count, soft, need in ((58, 22, 1300, 7, 0), (30, 11, 3600, 3, 0), (15, 6, 9000, 1.3, 3.5), (10, 4.4, 7000, 0.9, 7),
                                             (8, 3.4, 9000 if fine else 0, 0.5, 9)):
        ref = blur(src, soft)
        gx, gy = cv2.Sobel(blur(lum, soft), cv2.CV_32F, 1, 0), cv2.Sobel(blur(lum, soft), cv2.CV_32F, 0, 1)
        jx, jy, jc = blur(gx * gx, soft * 2), blur(gy * gy, soft * 2), blur(gx * gy, soft * 2)
        flow = 0.5 * np.arctan2(2 * jc, jx - jy) + np.pi / 2           # wzdłuż krawędzi
        calm = np.sqrt(jx + jy) < 2.0
        flow = np.where(calm, 0.35 * noise(90, 160, 5), flow)          # na gładkim – leniwe, prawie poziome
        detail = blur(np.abs(lum - blur(lum, soft * 2.5)), soft)
        if need:                                                       # drobny pędzel tylko tam, gdzie jest co rysować
            at = np.flatnonzero(detail > need)
            at = at[rng.integers(0, len(at), min(count, len(at) // 3))] if len(at) else at
            ys, xs = np.divmod(at, W)
            count = len(at)
        else:
            xs, ys = rng.integers(0, W, count), rng.integers(0, H, count)
        turns = np.rint((flow[ys, xs] + rng.normal(0, 0.22, count)) / np.pi * 16).astype(int) % 16
        kinds, tone = rng.integers(0, 6, count), rng.normal(1.0, 0.075, count)
        for x, y, t, k, m in zip(xs, ys, turns, kinds, tone):
            s = stamp(length, width, int(t), int(k))
            r = s.shape[0] // 2
            x0, x1, y0, y1 = max(0, x - r), min(W, x + r + 1), max(0, y - r), min(H, y + r + 1)
            a = s[y0 - y + r:y1 - y + r, x0 - x + r:x1 - x + r, None] * 0.82
            c = ref[y, x] * (m, m, m, 1)
            out[y0:y1, x0:x1] += (c - out[y0:y1, x0:x1]) * a
    return out


# --- treść ekranu ---

def layer(draw):
    """Rysunek w podwójnej wielkości → krycie 0…1."""
    im = Image.new("L", (W * 2, H * 2))
    draw(ImageDraw.Draw(im))
    return np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255


def text(s, x, y, size):
    f = ImageFont.truetype(str(FONT), size * 2)
    return layer(lambda d: d.text((x * 2, y * 2), s, 255, f, anchor="mm"))


def rect(x0, y0, x1, y1):
    return layer(lambda d: d.rectangle([v * 2 for v in (x0, y0, x1, y1)], 255))


def over(im, a, col, k=1.0):
    im += (np.float32(col) - im) * (a * k)[..., None]


def boot(im, f):
    """Start systemu: nazwa firmy i wiersze dopisywane od góry, kursor na końcu."""
    show = 1 - ss(20, 24, f)
    if show <= 0 or f < 6:
        return
    over(im, text("UNDEVIL INC.", CX, 96, 50), LIGHT, show * ss(6, 8, f))
    rng, y, last = np.random.default_rng(12), 156, (384, 156)
    for row in range(9):
        t, x = f - 7.5 - row * 1.35, 384
        if t < 0:
            break
        for _ in range(rng.integers(2, 6)):
            w = int(rng.integers(26, 88))
            if t >= 0.4 or row == 0:
                over(im, rect(x, y, x + w, y + 11), LIGHT if row % 4 else (156, 58, 66), show * 0.62)
            x += w + 13
        last = (x, y)
        y += 31
    if f % 6 < 4:
        over(im, rect(last[0], last[1] - 4, last[0] + 15, last[1] + 15), LIGHT, show)


def login(im, f):
    """Okno logowania: klepsydra firmy, pole hasła z kropkami, pasek ładowania dobiega do końca przed HIT."""
    a = ss(20, 23, f)
    if a <= 0:
        return
    g = 0.86 + 0.14 * a                                                 # okno wyskakuje
    bx = lambda x0, y0, x1, y1: rect(CX + x0 * g, CY + y0 * g, CX + x1 * g, CY + y1 * g)
    over(im, blur(bx(-206, -152, 218, 176), 9), INK, a * 0.8)            # cień
    over(im, bx(-212, -164, 212, 164), MIST, a)
    over(im, bx(-207, -159, 207, 159), PLATE, a)
    over(im, bx(-207, -159, 207, -126), RED, a)
    over(im, text("UNDEVIL INC.", CX - 88 * g, CY - 142 * g, 28), LIGHT, a * 0.9)
    over(im, bx(182, -150, 198, -135), LIGHT, a * 0.7)
    glass = [(-34, -104), (34, -104), (7, -58), (34, -12), (-34, -12), (-7, -58)]
    over(im, layer(lambda d: d.polygon([((CX + x * g) * 2, (CY + y * g) * 2) for x, y in glass], 255)), LIGHT, a * 0.8)
    over(im, bx(-42, -112, 42, -103), LIGHT, a)
    over(im, bx(-42, -13, 42, -4), LIGHT, a)
    over(im, bx(-150, 18, 150, 60), INK, a * 0.9)
    for i in range(int(np.clip((f - 23) / 1.2, 0, 8))):                   # hasło
        over(im, layer(lambda d: d.ellipse([(CX - 134 + i * 35) * 2, (CY + 30) * 2, (CX - 115 + i * 35) * 2, (CY + 49) * 2], 255)), LIGHT)
    over(im, bx(-150, 92, 150, 124), INK, a * 0.9)
    p = ss(25, 38, f)
    if p > 0:
        over(im, rect(CX - 144, CY + 98, CX - 144 + 288 * p, CY + 118), (170, 52, 58))


def screen(f):
    """Podmalówka: RGB i widoczność nowej ilustracji (H, W, 4)."""
    im = np.zeros((H, W, 3), np.float32)
    glow = np.exp(-((X - CX) / 420) ** 2 - ((Y - 250) / 260) ** 2)[..., None]
    im += np.float32(GLASS) + (np.float32(VIOLET) - GLASS) * glow * (0.55 + 0.45 * ss(20, 38, f))
    im *= (1 + 0.1 * noise(40, 90, 3))[..., None]
    boot(im, f)
    login(im, f)
    tear = noise(9, 960, 40 + f // 2) * (9 * np.exp(-f / 5) + 26 * np.exp(-((f - HIT) / 3.5) ** 2) + 0.5)  # rozjechane linie
    hand = lambda seed: noise(17, 23, seed) * 1.9 + noise(6, 8, seed + 1) * 0.7      # kształty krzywe, jak z ręki
    im = cv2.remap(im.astype(np.float32), (X + tear + hand(20)).astype(np.float32), (Y + hand(22)).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    snow = 1 - ss(3, 11, f)                                             # szum pustego kanału
    if snow > 0:
        n = np.maximum(noise(5, 17, 60 + f), noise(8, 34, 160 + f) * 0.9)
        n = ss(-0.5, 1.9, n) * (0.8 + 0.3 * noise(60, 960, 260 + f // 2))
        im = im * (1 - snow) + snow * (np.float32(GLASS) + (np.float32((170, 150, 162)) - GLASS) * np.clip(n, 0, 1)[..., None])
    bar = np.exp(-((Y - ((f * 17) % 760 - 110)) / 46) ** 2)[..., None]   # pas odświeżania sunie w dół
    im += bar * np.float32(VIOLET) * 0.3 * (1 - ss(46, 58, f))
    # rozbłysk: od okna na cały ekran, potem przygasa i z jasności wyłania się postać
    r = np.hypot((X - CX) / 1.5, Y - CY) + noise(46, 60, 8) * 26
    front = ss(HIT - 6, HIT, f) * 620
    flash = (1 - ss(front - 190, front + 20, r)) * (1 - ss(HIT + 1, HIT + 14, f + noise(26, 150, 9) * 1.4))
    if f >= HIT:                                                        # okna już nie ma – pod blaskiem sam ekran
        im = np.float32(GLASS) + (np.float32(VIOLET) - GLASS) * glow
    blaze = np.float32((74, 59, 88)) + np.float32((92, 78, 76)) * np.exp(-(r / 235) ** 2)[..., None] * (1 + 0.1 * noise(50, 150, 17))[..., None]
    im += (blaze - im) * np.clip(flash, 0, 1)[..., None]
    seen = ss(HIT + 2, HIT + 11, f + noise(14, 480, 10) * 1.8 - r / 160)   # postać łapie się pasami, najpierw pośrodku
    keep = 1 - seen * (1 - 0.35 * (1 - ss(HIT + 8, HIT + 20, f)))
    im *= keep[..., None]
    # obudowa: gruba ciemna rama z krągłym oknem; na końcu widz wjeżdża w ekran
    z = 1 + 0.42 * ss(HIT + 11, HIT + 25, f) ** 1.3
    q = ((np.abs(X - W / 2) / (W / 2 * 0.945 * z)) ** 7 + (np.abs(Y - H / 2) / (H / 2 * 0.905 * z)) ** 7) ** (1 / 7) + noise(30, 30, 11) * 0.0018
    case = ss(0.995, 1.008, q)
    im *= (1 - 0.6 * ss(0.8, 1.0, q) * (1 - ss(HIT + 14, HIT + 24, f)))[..., None]  # szkło ciemnieje ku krawędzi
    seen = seen * (1 - 0.6 * ss(0.8, 1.0, q) * (1 - ss(HIT + 14, HIT + 24, f)))
    lit = float(im.mean()) / 90
    rim = np.exp(-((q - 1.026) / 0.02) ** 2)[..., None]
    shell = np.float32((25, 21, 30)) * (1 + 0.16 * noise(22, 60, 12))[..., None] * (1.35 - 0.7 * Y / H)[..., None] + rim * np.float32(MIST) * (0.12 + 0.42 * lit)
    im += (shell - im) * case[..., None]
    return np.dstack([im, seen * (1 - case)]).astype(np.float32), case


def frame(job):
    f, out, bg = job
    src, case = screen(f)
    a = dabs(src, f // BOIL, fine=f < HIT)  # nazwa firmy ma się dać przeczytać
    # linie kineskopu: miękkie, lekko falujące; na postaci trzymają się najdłużej i znikają z obudową
    k = (1 - ss(HIT + 13, HIT + 24, f)) * (1 - case)
    wave = 0.5 + 0.5 * np.sin((Y + noise(70, 120, 13) + f * 0.5) * 2 * np.pi / 6)
    a = blur(a * (1 - 0.3 * k * wave)[..., None], 0.7)
    end = ss(N - 6, N - 1, f)                                           # ostatnia klatka = czysta ilustracja
    rgb, new = a[..., :3] * (1 - end), a[..., 3] * (1 - end) + end
    if f <= HIT:
        new = new * 0
    rgb = np.clip(rgb + 0.5, 0, 255).astype(np.uint8)
    mask = np.clip(np.dstack([new * 0, new, new * 0]) * 255 + 0.5, 0, 255).astype(np.uint8)
    np.savez_compressed(out / f"f_{f:02d}.npz", b=rgb, bm=mask)
    if bg:
        new = np.asarray(Image.open(bg).convert("RGB").resize((W, H)), np.float32)
        pv = rgb + new * (mask[..., 1:2] / 255)
        Image.fromarray(np.clip(pv, 0, 255).astype(np.uint8)).save(out / f"pv_{f:02d}.png")
    return f


def pack(src):
    from pack import save
    rows = -(-N // COLS)
    a, b = (np.zeros((rows * H, COLS * W, 3), np.uint8) for _ in range(2))
    for i in range(N):
        d = np.load(src / f"f_{i:02d}.npz")
        y, x = i // COLS * H, i % COLS * W
        a[y:y + H, x:x + W] = np.sqrt(d["b"] / 255.0) * 255 + 0.5
        b[y:y + H, x:x + W] = d["bm"]
    save(Image.fromarray(a), "char_enter_3d_condemned.webp", quality=92, method=6)
    save(Image.fromarray(b), "char_enter_3d_condemned_mask.webp", lossless=True, quality=60, method=4, exact=True)
    h = np.zeros((N * 2, 1, 12), "<f4")
    h[..., :9] = np.eye(3).ravel()
    save(Image.fromarray(np.frombuffer(h.tobytes(), np.uint8).reshape(N * 2, -1, 4), "RGBA"), "char_enter_3d_condemned_path.png")


def main():
    out = Path(sys.argv[1])
    opt = dict(a[2:].split("=", 1) for a in sys.argv[2:] if "=" in a)
    if "--pack" in sys.argv:
        return pack(out)
    out.mkdir(parents=True, exist_ok=True)
    fs = [int(v) for v in opt["frames"].split(",")] if "frames" in opt else range(N)
    with ProcessPoolExecutor(3) as ex:
        for f in ex.map(frame, [(f, out, opt.get("bg")) for f in fs]):
            print(f, end=" ", flush=True)
    print()


if __name__ == "__main__":
    main()
