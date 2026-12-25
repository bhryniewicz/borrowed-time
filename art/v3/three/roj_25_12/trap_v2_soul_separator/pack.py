#!/usr/bin/env python3
"""Rendery klatek v2 -> sprite, taśmy idle (6) i work (8), klatka 240x240. python3 pack.py <surowe> <katalog wyjściowy> <katalog podglądu>"""
import json, sys
from math import cos, sin, radians, hypot
from pathlib import Path
import numpy as np
from PIL import Image
HERE = Path(__file__).resolve().parent
REPO = HERE.parents[4]
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.load(open(REPO / "assets/palette/tokens.json"))["color"]["tokens"] if t["value"][0] == "#"}
N, S, PX = 120, 8, 2
STONE, IRON, GEM, BRASS, EMBER, DARK, CLOTH, SOUL, EYE, LAMP, TRIM, BACK, GLASS, SIGN, STAMP = range(1, 16)
T = lambda *n: np.array([TOK[k] if isinstance(k, str) else TOK[k[0]] * (1 - k[2]) + TOK[k[1]] * k[2] for k in n])
RAMP = {
    STONE: T("iron-shadow", "void-2", "wall-seam", "panel", ("panel", "ash-light", .55), "ash-light", ("ash-light", "flesh", .25)),
    TRIM: T("void", "wall-seam", "panel", ("panel", "ash-light", .5), "ash-light", ("ash-light", "flesh", .4), ("ash-light", "flesh", .75)),
    IRON: T("iron-shadow", "void-2", "panel", ("panel", "ash-light", .5), "ash-light", ("ash-light", "flesh", .4), ("ash-light", "bone-shade", .5)),
    BACK: T("void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel"),
    DARK: T("iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light", ("ash-light", "flesh", .3)),
    BRASS: T(("void", "gold-dark", .35), ("void", "gold-dark", .7), "gold-dark", ("gold-dark", "gold", .5), "gold", ("gold", "bone", .4)),
    CLOTH: T("scab-dark", ("scab-dark", "scab", .5), "scab", ("scab", "blood", .5), "blood", "blood"),
    SIGN: T("flesh", "bone-shade", "bone"),
    SOUL: T("grace-dark", ("grace-dark", "grace", .5), "grace", "grace", ("grace", "bone", .3), ("grace", "bone", .65)),
}
LIGHT = {"off": T("scab-dark", "scab", "blood", "flesh"), "red": T("scab", "blood", "alarm", "bone-shade"), "hot": T("blood", "alarm", ("alarm", "gold", .45), "bone"),
         "g1": T("void", ("void", "grace-dark", .6), "grace-dark", "grace"), "g2": T("grace-dark", "grace", ("grace", "bone", .3), "bone"), "g3": T("grace", ("grace", "bone", .35), ("grace", "bone", .7), "bone")}
# lampy łuku od prawej (przy słoju) do lewej: w spoczynku jaśnieje jedna po drugiej, w pracy zielenieją od dołu i gasną w stronę słoja
R, O, H, A, B, C = "red", "off", "hot", "g1", "g2", "g3"
LAMPS = {"idle": [[R] * 5, [R, R, R, R, H], [R, R, R, H, R], [R, R, H, R, R], [R, H, R, R, R], [H, R, R, R, R]],
         "work": [[R] * 5, [O, R, R, R, O], [B, O, R, O, B], [B, B, O, B, B], [C] * 5, [C, C, B, B, B], [C, B, A, O, O], [B, O, O, R, R]]}
GEMS = {"idle": [R] * 6, "work": [R, R, B, B, C, B, O, R]}
GLOW = {"idle": [0, .1, .18, .12, 0, -.1], "work": [0, .15, .3, .45, .6, -.25, -.2, -.1]}      # żar latarni; klatka 0 wspólna
LEVEL = {"idle": [.5, .5, .55, .55, .5, .5], "work": [.5, .45, .4, .4, .4, .45, .6, .9]}        # poziom w słoju
JAR = {"idle": [0, 0, 1, 1, 0, 0], "work": [0, 0, 0, 0, 1, 1, 2, 3]}                            # jasność słoja
NEEDLE = {"idle": [150, 146, 142, 146, 150, 154], "work": [150, 125, 95, 60, 25, 50, 90, 130]}  # wskazówka, stopnie
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375
SIGNMAP = ["..#######..", "..#######..", "...#ggg#...", ".##ggggg##.", ".#gvgggvg#.", ".#gvgggvg#.", ".#ggggggg#.", ".#g.g.g.g#.", ".#########."]
Pi = .22
prj = lambda x, y, z: (60 + x, 60 - ((y - 4 - 46) * cos(Pi) - z * sin(Pi)))    # jednostki sceny -> komórka (x, y); -4 = przesunięcie bryły w scene.js


def load(d, n):
    a = np.asarray(Image.open(Path(d) / f"{n}.png").convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)


def sprite(raw, name, base=None, plate=None):
    kind, fr = (name[:-1], int(name[-1])) if name != "plate" else ("idle", 0)
    ids = load(raw, name + "_id")
    pid = np.rint(ids[..., 0] / 16).astype(int)
    lit, red, grn = (load(raw, f"{name}_{k}")[..., 0] / 255 for k in ("lit", "red", "green"))
    cnt = np.stack([(pid == i).sum(-1) for i in range(15)], -1).astype(float)
    cnt[..., EYE] *= 1.6; cnt[..., 0] *= 1.15
    P = cnt.argmax(-1)
    m = pid == P[..., None]
    w = np.maximum(m.sum(-1), 1)
    L, Rd, G = ((v * m).sum(-1) / w for v in (lit, red, grn))
    mov = ((ids[..., 1] > 128) & m).sum(-1) * 2 > w
    k = mov & np.isin(P, (BRASS, IRON)); L[k] = np.maximum(L[k], .3 + L[k] * .45)       # pierścień bokiem do światła nie ginie w czerni
    rng = np.random.default_rng(3)
    patch = np.kron(rng.normal(0, 1, (N // 3, N // 4)), np.ones((3, 4)))
    out = np.zeros((N, N, 4))
    yy, xx = np.mgrid[:N, :N]
    for i, ramp in RAMP.items():
        k = P == i
        v = np.clip(L / .96, 0, 1) ** .9
        if i in (STONE, TRIM):
            v = v + .022 * patch
        out[k, :3] = ramp[np.clip(np.floor(v * len(ramp)), 0, len(ramp) - 1).astype(int)[k]]
    solid = np.isin(P, (STONE, TRIM, IRON, BACK, DARK, BRASS))          # żar i zieleń odbite skokowo na bryłach
    for f, col in ((np.clip(Rd * 1.1, 0, .6), TOK["blood"]), (np.clip(G * .8, 0, .45), TOK["grace-dark"])):
        f = np.clip(np.floor(f * 5 + BAYER[yy % 2, xx % 2] * .3) / 5, 0, 1) * solid
        out[..., :3] = out[..., :3] * (1 - f[..., None]) + (col * (.5 + .8 * np.clip(L, 0, 1))[..., None]) * f[..., None]
    # latarnia: wielki czerwony żar, jądro jasne u dołu
    k = P == EMBER
    cx, cy = prj(0, 41, 0); y0, y1 = cy - 11, cy + 11
    h = (yy - y0) / (y1 - y0); ph = fr * 2 * np.pi / (6 if kind == "idle" else 8)
    core = 1.2 + GLOW[kind][fr] - np.abs(xx + .5 - cx - np.sin(yy * .55 + ph) * 1.3) / 5.4 - (1 - h) * .6
    er = T("scab", "blood", "alarm", "alarm", ("alarm", "gold", .5), ("gold", "bone", .55))
    out[k, :3] = er[np.clip(np.floor(core * 4.6), 0, 5).astype(int)][k]
    # lampy łuku i kamienie pierścienia
    bx, by = prj(0, 51, 2.5)
    idx = np.clip(np.rint(np.degrees(np.arctan2(by - yy - .5, xx + .5 - bx)) / 45), 0, 4).astype(int)
    idx[(xx < 60) & (yy + .5 >= by)] = 4
    q = np.digitize(L, (.42, .72, .93))
    for i in range(5):
        k = (P == LAMP) & (idx == i); out[k, :3] = LIGHT[LAMPS[kind][fr][i]][q[k]]
    k = P == GEM; out[k, :3] = LIGHT[GEMS[kind][fr]][np.minimum(q + 1, 3)[k]]
    # słój: ciecz do poziomu, dwa kłęby, blik na szkle
    k = P == GLASS
    jx, jt = prj(35, 35, 12); _, jb = prj(35, 17, 12)
    lv = jb + 1.5 - (jb - jt) * LEVEL[kind][fr]; g = JAR[kind][fr]
    liq = [T(("void", "grace-dark", .75), "grace-dark", "grace"), T("grace-dark", "grace", "grace"), T("grace-dark", "grace", ("grace", "bone", .35)), T("grace", ("grace", "bone", .35), ("grace", "bone", .7))][g]
    side = np.digitize(-(xx + .5 - jx), (-3.5, 2.5))
    out[k, :3] = np.where((yy >= lv)[..., None], liq[side], T("iron-shadow", "void-2", "panel")[side])[k]
    k2 = k & (np.abs(yy - np.floor(lv) - 1) < .6); out[k2, :3] = TOK["grace"] * .7 + TOK["bone"] * .3
    for n, bx2 in enumerate((-3, 2)):
        t = ((fr / (6 if kind == "idle" else 8)) + n * .5) % 1
        kb = k & (np.hypot(xx + .5 - jx - bx2, yy - (jb - 1 - t * 8)) < 1.3) & (yy > lv + 1); out[kb, :3] = TOK["grace"] * .4 + TOK["bone"] * .6
    k3 = k & (np.abs(xx + .5 - jx + 5) < .7) & (yy > jt + 3) & (yy < jt + 9); out[k3, :3] = TOK["bone-shade"]
    out[P == EYE, :3] = TOK["void-deep"]
    # czerwona emaliowana tabliczka ze słojem (znak rodziny) – nieruchoma
    gx, gy = prj(0, 5.5, 18); x0, y0_ = int(gx) - 13, int(gy) - 7
    for y in range(15):
        for x in range(26):
            c = TOK["gold"] if y == 0 or x == 0 else TOK["gold-dark"] if y == 14 or x == 25 else TOK["blood"] if y < 9 else TOK["blood"] * .75 + TOK["scab"] * .25
            out[y0_ + y, x0 + x, :3] = c; P[y0_ + y, x0 + x] = STAMP; mov[y0_ + y, x0 + x] = False
    for y, row in enumerate(SIGNMAP):
        for x, ch in enumerate(row):
            if ch != ".":
                out[y0_ + 3 + y, x0 + 7 + x, :3] = {"#": TOK["bone"], "g": TOK["grace"], "v": TOK["void-deep"]}[ch]
            elif 2 < y < 8 and 1 < x < 9:
                out[y0_ + 3 + y, x0 + 7 + x, :3] = TOK["void-deep"]
    # wielki manometr: tarcza z papieru, czerwone pole, gruba wskazówka
    mx, my = prj(-31, 22, 18); mx, my = int(mx), int(my)
    a = radians(NEEDLE[kind][fr])
    for y in range(-9, 10):
        for x in range(-9, 10):
            d = hypot(x, y)
            if d > 9.3:
                continue
            ang = np.degrees(np.arctan2(-y, x))
            c = TOK["void-deep"] if d > 8.4 else (TOK["gold"] if x + y < 1 else TOK["gold-dark"]) if d > 6.3 else TOK["bone"] if x + y < 4 else TOK["bone-shade"]
            if 3.4 < d <= 6.3 and -25 < ang < 70:
                c = TOK["alarm"] if ang > 10 else TOK["blood"]
            u, v = x * cos(a) - y * sin(a), x * sin(a) + y * cos(a)
            if d <= 6.3 and ((-1.6 < u < 5.6 and abs(v) < .95) or d < 1.6):
                c = TOK["void"]
            out[my + y, mx + x, :3] = c; P[my + y, mx + x] = STAMP; mov[my + y, mx + x] = d <= 6.3
    mov |= np.isin(P, (EMBER, LAMP, GLASS))                             # świecące: zmieniają kolor, nie kształt
    if name == "plate":
        return out, P, mov
    # części nieruchome: kolor zawsze z klatki spoczynku 0, a tam, gdzie była zasłonięta - z tła bez części ruchomych
    st = (P > 0) & ~mov
    if base is None:
        base = (out.copy(), P, mov)
    same = st & (base[1] == P) & ~base[2]
    out[same] = base[0][same]
    if plate is not None:
        k = st & ~same & (plate[1] > 0) & ~plate[2]
        P = np.where(k, plate[1], P); out[k] = plate[0][k]
    glow = np.isin(P, (EMBER, LAMP, GEM, EYE, SOUL, GLASS, STAMP, SIGN))
    e = np.zeros_like(glow)                                             # rysa na krawędzi brył
    for dy, dx in ((-1, 0), (0, -1)):
        Q = np.roll(P, (-dy, -dx), (0, 1))
        e |= (P != Q) & (P > 0) & (Q > 0) & ~glow & ~np.isin(Q, (GEM, EYE, SIGN))
    out[e, :3] *= .55
    body = P > 0
    body[[0, -1]] = False; body[:, [0, -1]] = False
    out[body, 3] = 255; out[~body] = 0
    ring = np.zeros_like(body); near = np.zeros_like(body)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= np.roll(body, (dy, dx), (0, 1)); near |= np.roll(P == SOUL, (dy, dx), (0, 1))
    out[ring & ~body] = (*TOK["void-deep"], 255)
    g = near & (P != SOUL) & (P != EYE)
    out[g] = (*(TOK["void"] * .55 + TOK["grace-dark"] * .45), 255)
    img = Image.fromarray(np.rint(out).clip(0, 255).astype(np.uint8), "RGBA")
    return img.resize((N * PX, N * PX), 0), base, st


FLOOR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"


def previews(sets, out, dst):
    F = 240
    fl = Image.open(FLOOR).convert("RGB")
    f240, f120 = fl.crop((620, 915, 860, 1155 - 90)).resize((240, 240), 0) if False else fl.crop((200, 780, 440, 1020)), fl.crop((250, 800, 370, 920))
    o1 = [Image.open(out / f"anim_trap_soul_separator_{k}.png").convert("RGBA") for k in ("idle", "work")]
    old = [[s.crop((i * F, 0, i * F + F, F)) for i in range(s.width // F)] for s in o1]
    o = Image.new("RGB", (8 * F, 3 * F + 20), (27, 26, 29))
    x = 0
    for im in (old[0][0], sets[0][0], old[1][4], sets[1][4]):       # v1 | v2 spoczynek, v1 | v2 uderzenie
        o.paste(f240, (x, 0)); o.paste(im, (x, 0), im); x += F
    for im in (old[0][0], sets[0][0], old[1][3], sets[1][3], old[1][4], sets[1][4], old[1][6], sets[1][6]):
        i = (x - 4 * F) // 120
        t = im.resize((120, 120), 0); o.paste(f120, (x, 0)); o.paste(t, (x, 0), t)
        t = im.resize((120, 120), Image.LANCZOS); o.paste(f120, (x, 120)); o.paste(t, (x, 120), t); x += 120
    for r, ims in enumerate(sets):
        for i, im in enumerate(ims):
            o.paste(im, (i * F, F + 10 + r * (F + 10)), im)
    o.save(dst / "podglad.png")
    fr = []
    for i in range(48):                                             # spoczynek 5 kl./s, praca 10 kl./s; góra v1, dół v2
        c = Image.new("RGB", (4 * F // 2 + 2 * F, F), (27, 26, 29))
        for j, ims in enumerate((old[0], sets[0], old[1], sets[1])):
            im = ims[(i // 2 if j < 2 else i) % len(ims)]; t = im.resize((120, 120), 0)
            c.paste(f120, (j % 2 * 120, j // 2 * 120)); c.paste(t, (j % 2 * 120, j // 2 * 120), t)
            if j % 2:
                X = F + (j // 2) * F; c.paste(f240, (X, 0)); c.paste(im, (X, 0), im)
        c2 = c.crop((0, 0, 3 * F, F)); fr.append(c2)
    pal = fr[4].quantize(160, dither=0)
    fr = [f.quantize(palette=pal, dither=0) for f in fr]
    fr[0].save(dst / "podglad.gif", save_all=True, append_images=fr[1:], duration=100, loop=0)


if __name__ == "__main__":
    raw, out, dst = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    plate = sprite(raw, "plate")
    i0, base, _ = sprite(raw, "idle0")
    i0.save(out / "trap_v2_soul_separator.png")
    sets = []
    for kind, n in (("idle", 6), ("work", 8)):
        ims, sts = [], []
        for k in range(n):
            im, _, st = sprite(raw, f"{kind}{k}", base, plate); ims.append(im); sts.append(st)
        sheet = Image.new("RGBA", (240 * n, 240))
        for k, im in enumerate(ims):
            sheet.paste(im, (240 * k, 0))
        sheet.save(out / f"trap_v2_soul_separator_{kind}.png")
        # kontrola: komórka nieruchoma we wszystkich klatkach i bez ruchomego sąsiada nie może zmienić ani piksela
        still = np.all(sts, 0); far = still.copy()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            far &= np.roll(still, (dy, dx), (0, 1))
        A = np.stack([np.asarray(i)[::2, ::2].astype(int) for i in ims]); ch = (A != A[0]).any((0, -1))
        print(kind, sheet.size, "komórek stałych:", int(far.sum()), "z tego zmienionych:", int((ch & far).sum()), "| zmian na klatkę:",
              [int((A[k] != A[(k + 1) % n]).any(-1).sum()) for k in range(n)], "| bbox:", [i.getbbox() for i in ims][:5:4])
        sets.append(ims)
    print("work0 == idle0, różnych px:", int((np.asarray(sets[0][0]) != np.asarray(sets[1][0])).any(-1).sum()), "| bbox v1:", Image.open(out / "trap_soul_separator.png").getbbox())
    previews(sets, out, dst)
