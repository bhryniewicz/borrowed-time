#!/usr/bin/env python3
"""python3 pack.py <katalog renderu> [podglad.png] -> assets/sprites/v3/roj/banner_cloth_*.png

Render (jasność + numer części) → komórki 2×2 px; ton części ze skokowej rampy złożonej z tokenów palety, haft i złote
lamówki rysowane na kratce. Znaki fal to mapy znaków poniżej (kratka 24×24, ×2).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
W, H, SS, PX = 450, 180, 4, 2
CX, SOCK_Y, PITCH = W // 2, 31, 52
SMALL = (35, 2, 415, 54)  # wycięcie małego pasa z płótna taśmy
X, Y = np.meshgrid(np.arange(W), np.arange(H))
mix = lambda a, b, t: C[a] * (1 - t) + C[b] * t
CLOTH = [mix("iron-shadow", "scab-deep", .7), mix("scab-deep", "panel", .15), mix("scab-dark", "panel", .2), mix("scab", "void-2", .5),
         mix("scab", "panel", .42), mix("scab", "panel", .24), mix("scab", "panel", .1) * .9 + C["flesh"] * .1]
BRASS = [C["void"], mix("scab-deep", "gold-dark", .35), mix("scab-dark", "gold-dark", .7), C["gold-dark"], mix("gold-dark", "gold", .55), C["gold"], mix("gold", "bone", .6)]
THREAD = [mix("scab-dark", "gold-dark", .25), mix("scab-dark", "gold-dark", .6), C["gold-dark"], mix("gold-dark", "gold", .6), C["gold"]]
BONE = [mix("scab", "flesh", .6), mix("scab", "flesh", .8), C["flesh"], C["bone-shade"]]
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16
rng = np.random.default_rng(12)

EMBLEM = """
.B.........
BB.........
BBb.......B
.BBb.....BB
..BBBb..bBB
...bBBBBBBB
.....bBBBBB
.........BB
.........BB
.....B...BB
....BBBBBBB
....BBBBBBB
.....B...BB
.........BB
.........BB
.........BB
.........BB
.........bB
..........B
"""
ICONS = {
    "normal": """
...........B
..........BB
.........BBB
........BBBB
.......BBBBb
......BBBBbb
......FBBBbb
.......FFbbb
........FFFb
.........FFF
..........FF
...........F
""",
    "miniboss": """
...B........
...BB.......
...BBb......
...bBBb.bBBB
....bBBBBBBB
.....bBBBBBB
......BBBBBB
......BKKKBB
......BKRKBB
......bBKKBB
......bBBBBK
.......bBBBK
........BBBB
........BKBK
........bKbK
""",
    "boss": """
...........G
.B.....G..GG
.BB....GG.GG
.BBb...GGGGG
.BBBb..gGGGR
..BBBb.ggggg
..bBBBBBBBBB
....bBBBBBBB
.....bBBBBBB
......BKKKBB
......BKRRKB
......BKKRKB
......bBKKBB
......bBBBBK
.......bBBBK
.......bBBBB
........BKBK
........BKBK
........b.b.
"""}
STATE = {  # B, b, F, R, G, g – barwy stanów; „next” bez podświetlenia, „done” nadpalone
    "now": ("bone", "bone-shade", "flesh", "alarm", "gold", "gold-dark"),
    "next": ("flesh", "flesh-dark", "ash-light", "blood", "gold-dark", "scab-dark"),
    "done": ("flesh-dark", "ash-light", "panel", "void", "ash-light", "panel")}


def noise(px, py, sx, sy, seed):
    """Szum wygładzony o okresie (px, py)."""
    r = np.random.default_rng(seed).random((py, px))
    fy, fx = np.meshgrid(np.fft.fftfreq(py), np.fft.fftfreq(px), indexing="ij")
    r = np.real(np.fft.ifft2(np.fft.fft2(r) * np.exp(-2 * np.pi ** 2 * ((fx * sx) ** 2 + (fy * sy) ** 2))))
    return (r - r.mean()) / r.std()


STREAK = noise(PITCH, 512, .6, 7, 1)
WILD = noise(W, H, .8, 11, 2) * .8 + noise(W, H, 9, 9, 3)
JAG = noise(W, H, 1.2, 1.2, 4)


def grow(m, diag=False):
    g = m.copy()
    g[1:] |= m[:-1]
    g[:-1] |= m[1:]
    g[:, 1:] |= m[:, :-1]
    g[:, :-1] |= m[:, 1:]
    return g


k_ring = lambda s: s["half"] / 168


def rows(txt):
    return [r + r[::-1] for r in txt.strip().split("\n")]


def tails(half):
    """Dolny brzeg dużego płata: pięć trójkątnych końców, środkowy najdłuższy."""
    u, y = (np.arange(W) + .5 - CX) / half, np.zeros(W)
    for c, l in zip((-.8, -.4, 0, .4, .8), (20, 29, 43, 29, 20)):
        y = np.maximum(y, 125 + l * (1 - np.abs(u - c) / .2))
    return np.round(y + JAG[60] * .8)


def frame(src, s):
    lum = np.asarray(Image.open(src / f"{s['name']}_lum.png").convert("L"), float).reshape(H, SS, W, SS).swapaxes(1, 2).reshape(H, W, -1) / 255
    raw = np.asarray(Image.open(src / f"{s['name']}_id.png").convert("RGB"))[..., 0]
    ids = np.round(raw / 20).astype(int).reshape(H, SS, W, SS).swapaxes(1, 2).reshape(H, W, -1)
    cnt = np.stack([(ids == k).sum(2) for k in range(7)], 2)
    cid = cnt.argmax(2)
    on = ids == cid[..., None]
    L = (lum * on).sum(2) / on.sum(2)
    k = 168 / s["half"]
    big = 1 - min(1, s["p"])
    cloth = cid == 1
    edge = tails(s["half"])
    cloth &= Y <= edge[None]
    fray = (np.abs(X + .5 - CX) > s["half"] - 1.2 + JAG * .7) & cloth  # postrzępione boki
    cloth &= ~fray
    cid[(cid == 1) & ~cloth] = 0
    whole = cloth | ((np.abs(X + .5 - CX) < 20) & (Y < 40))  # lamówka: bez rozpruć i wycięcia koła
    if s["p"] == 0:  # rozprucia na końcach
        for x, y0 in ((96, 128), (301, 131), (377, 127)):
            m = (np.abs(X - x - (Y - y0) * .12) < .8 + (Y - y0) * .035) & (Y >= y0)
            cid[m & (cid == 1)] = 0
        cloth = cid == 1
    out = np.zeros((H, W, 3))
    tex = STREAK[Y % 512, np.round((X - CX) * k + s["dx"]).astype(int) % PITCH] * .018 + WILD * .026 * big
    n = X + .5 - CX
    t = np.clip((L - .30) / .52, 0, 1) + tex
    fx, fy = np.abs(n) / 156, (Y - 73) / 35
    field = np.clip(1.25 - np.maximum(fx, np.abs(fy)) ** 8 * .6, 0, 1) * big
    t -= .17 * field * cloth
    cut = lambda ramp, v: np.array(ramp)[np.clip((v * len(ramp)).astype(int), 0, len(ramp) - 1)]
    fabric = (cid == 1) | (cid == 2) | (cid == 3)
    tone = np.where(cid == 2, t + .06, t)
    tone = np.where(cid == 3, np.clip((L - .32) / .58, 0, 1) + tex * .8, tone)
    out[fabric] = cut(CLOTH, tone)[fabric]
    br = np.clip((L - .30) / .60, 0, 1) ** 1.25
    metal = (cid == 4) | (cid == 5)
    dx = (X + .5 - CX) / k_ring(s) + s["dx"] - PITCH / 2
    dx = dx - np.round(dx / PITCH) * PITCH  # obręcz gniazda: światło po kącie, bez cienia drążka
    dy = Y + .5 - SOCK_Y
    br = np.where(cid == 5, .56 + .42 * (-.62 * dx - .78 * dy) / np.maximum(np.hypot(dx, dy), 1), br)
    out[metal] = cut(BRASS, br)[metal]
    hole = cid == 6
    out[hole] = C["void-deep"]
    sh = hole & ~np.roll(hole, 3, 0)  # cień górnej krawędzi gniazda, dół odrobinę jaśniejszy
    out[sh] = C["ink"]

    # haft i lamówki – tylko na płótnie, ton wg fałd
    def sew(m, ramp, lift=0.):
        m = m & (cid == 1)
        out[m] = cut(ramp, np.clip(t + .17 * field + lift, 0, 1))[m]
    if s["p"] < .6:
        inner = whole.copy()
        inner[:20] = True
        for _ in range(3):
            inner &= ~grow(~inner)
        i2 = inner & ~grow(~inner)
        lim = Y < (s["roll"] - s["rr"] if s["roll"] else 999)
        sew(inner & ~i2 & lim & (Y > 20), THREAD, .12)
        keep = {0: 1, .06: .8, .2: .35}.get(s["p"], 0)
        soft = BAYER[Y % 4, X % 4] < keep
        x0, x1, y0, y1 = CX - 156, CX + 155, 38, 108
        cor = np.minimum(np.minimum(X - x0, x1 - X), 99) + np.minimum(Y - y0, y1 - Y)
        box = (X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1)
        fr = box & ((X == x0) | (X == x1) | (Y == y0) | (Y == y1)) & (cor > 7)
        notch = box & (np.maximum(X - x0, 0) + (Y - y0) >= 0) & (cor == 7)
        sew((fr | notch) & soft, THREAD, .0)
        sew(((np.abs(np.abs(n) - 58) < 44) & (Y == 86) & (X % 6 < 4)) & soft, THREAD, -.1)
        dia = np.abs(X - CX + .5) + np.abs(Y - 86)
        sew((dia <= 5) & (dia > 1.6) & soft, THREAD, .1)
        em = rows(EMBLEM)
        for j, r in enumerate(em):
            for i, ch in enumerate(r):
                if ch != ".":
                    m = (Y == 121 + j) & (X == CX - len(r) // 2 + i)
                    sew(m, BONE, .1 if ch == "B" else -.15)
    if s["sock"] and s["p"] > .85:  # ścieg łączący fale jedzie z pasem
        u = np.round(n * k + s["dx"] - .5).astype(int) % PITCH
        sew((np.abs(Y - SOCK_Y) < 1) & (np.abs(((u + 0) % 13) - 6) < 3), THREAD, .15)
        sew((Y == 42) & (u % 4 < 2), THREAD, 0)
    # krawędzie części: 1 komórka cienia na płótnie wokół mosiądzu i rulonu, potem kontur sylwetki
    solid = cid > 0
    near = grow(metal) & fabric
    out[near] = C["void"]
    r3 = grow(cid == 3) & (cid == 1)
    out[r3] = CLOTH[0]
    line = grow(solid) & ~solid
    out[line] = C["void"]
    a = np.zeros((H, W, 4), np.uint8)
    a[..., :3] = np.round(out)
    a[..., 3] = (solid | line) * 255
    return a


def icon(kind, state):
    a = np.zeros((24, 24, 4), np.uint8)
    m = rows(ICONS[kind])
    col = dict(zip("BbFRGg", STATE[state]), K="void")
    y0 = 12 - len(m) // 2 if kind != "boss" else 2
    yy, xx = np.mgrid[0:24, 0:24]
    r = np.hypot(xx - 11.5, yy - 11.5)
    if state == "now":  # żar w gnieździe i złota obręcz z czterema promieniami
        for lim, c in ((9.7, "scab-dark"), (7.6, "scab"), (5.2, "blood")):
            a[r <= lim] = (*C[c].astype(int), 255)
        ring = (r > 9.7) & (r <= 11.6)
        a[ring] = (*C["gold"].astype(int), 255)
        a[ring & (xx + yy < 17)] = (*C["bone"].astype(int), 255)
        a[ring & (xx + yy > 29)] = (*C["gold-dark"].astype(int), 255)
    b = np.zeros_like(a)
    for j, row in enumerate(m):
        for i, ch in enumerate(row):
            if ch != ".":
                b[y0 + j, i] = (*C[col[ch]].astype(int), 255)
    on = b[..., 3] > 0
    if state == "done":  # wypalony brzeg z prawej-dołu, żarzące się krawędzie i skreślenie
        burn = xx + yy + np.array([0, 2, 1, 3, 0, 1])[xx % 6] > (32 if kind != "normal" else 29)
        ember = on & ~burn & grow(burn & on)
        b[burn] = 0
        b[ember] = (*C["scab"].astype(int), 255)
        on = b[..., 3] > 0
    line = grow(on) & ~on
    b[line] = (*C["void"].astype(int), 255)
    m2 = b[..., 3] > 0
    a[m2] = b[m2]
    if state == "done":
        d = xx + yy - 23
        s = (np.abs(d) <= 1) & (r < 10.5)
        a[grow(s) & ~s] = (*C["void"].astype(int), 255)
        a[s] = (*C["blood"].astype(int), 255)
        a[s & (d == -1)] = (*C["alarm"].astype(int), 255)
        a[s & (d == 1)] = (*C["scab"].astype(int), 255)
    return a


def save(a, name):
    im = Image.fromarray(a).resize((a.shape[1] * PX, a.shape[0] * PX), Image.NEAREST)
    im.save(OUT / name, optimize=True)
    print(name, im.size, len(np.unique(a.reshape(-1, 4), axis=0)), "barw")
    return im


def main():
    src = Path(sys.argv[1])
    st = {s["name"]: s for s in json.loads((src / "states.json").read_text())}
    mo = [frame(src, st[f"morph{i}"]) for i in range(8)]
    x0, y0, x1, y1 = SMALL
    sh = [frame(src, st[f"shift{i}"])[y0:y1, x0:x1] for i in range(6)]
    small = mo[7][y0:y1, x0:x1]
    assert (sh[5] == small).all(), "ostatnia klatka przesunięcia ≠ mały pas"
    assert mo[7][..., 3].sum() == small[..., 3].sum(), "mały pas ucięty"
    big = save(mo[0], "banner_cloth_big.png")
    sm = save(small, "banner_cloth_small.png")
    strip = save(np.hstack(mo), "banner_cloth_morph.png")
    shift = save(np.vstack(sh), "banner_cloth_shift.png")
    ic = {(k, s): save(icon(k, s), f"banner_cloth_wave_{k}_{s}.png") for k in ICONS for s in STATE}
    if len(sys.argv) > 2:
        preview(Path(sys.argv[2]), big, sm, strip, shift, ic, [st[f"shift{i}"]["dx"] for i in range(6)])


def waves(im, at, ic, seq, dx=0):
    """Znaki na środkach gniazd, przycięte jak w grze do x 66…694."""
    lay = Image.new("RGBA", (760, 104))
    for i, key in enumerate(seq):
        lay.alpha_composite(ic[key], (120 + i * 104 - 2 * dx - 24, 58 - 24)) if -20 < 96 + i * 104 - 2 * dx < 740 else None
    lay = lay.crop((66, 0, 694, 104))
    im.alpha_composite(lay, (at[0] + 66, at[1]))


def preview(dst, big, sm, strip, shift, ic, dxs):
    N, M, B = "normal", "miniboss", "boss"
    seq = [(N, "done"), (N, "done"), (N, "now"), (N, "next"), (M, "next"), (B, "next")]
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    for y in range(8, 24):  # zamaluj stary pasek fal ze zrzutu
        shot.paste(shot.crop((575, 6, 832, 7)), (575, y))
    shot.alpha_composite(sm, (322, 6))
    waves(shot, (322, 6), ic, seq)
    at = (252, 330)
    shot.alpha_composite(big, at)
    d = ImageDraw.Draw(shot)
    f = ImageFont.truetype(str(ROOT / "assets/fonts/GrenzeGotisch-Variable.ttf"), 84)
    f.set_variation_by_axes([600])
    g = ImageFont.truetype(str(ROOT / "assets/fonts/SpecialElite-Regular.ttf"), 24)
    for t, fo, y in (("Catacombs", f, 126), ("FLOOR 3", g, 196)):
        d.text((at[0] + 450, at[1] + y + 3), t, tuple(C["void-deep"].astype(int)), fo, "mm")
        d.text((at[0] + 450, at[1] + y), t, tuple(C["bone"].astype(int)), fo, "mm")
    shot.save(dst)
    # arkusz pomocniczy: taśmy i znaki
    s = Image.new("RGBA", (1840, 1560), tuple(C["void-2"].astype(int)) + (255,))
    for i in range(8):
        s.alpha_composite(strip.crop((i * 900, 0, i * 900 + 900, 360)).resize((450, 180), Image.LANCZOS), (10 + i % 4 * 456, 10 + i // 4 * 186))
    seq7 = [(N, "done"), (N, "done"), (N, "done"), (N, "now"), (M, "next"), (B, "next"), (N, "next")]
    for i in range(6):
        p = (20 + i % 2 * 900, 400 + i // 2 * 116)
        s.alpha_composite(shift.crop((0, i * 104, 760, i * 104 + 104)), p)
        waves(s, p, ic, seq7, dxs[i])
    for i, k in enumerate(ICONS):
        for j, t in enumerate(("done", "now", "next")):
            s.alpha_composite(ic[k, t].resize((192, 192), Image.NEAREST), (20 + (i * 3 + j) * 200, 770))
    s.alpha_composite(sm.crop((0, 0, 380, 104)).resize((1520, 416), Image.NEAREST), (20, 1000))
    s.save(dst.with_name("arkusz.png"))


main()
